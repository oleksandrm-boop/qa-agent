#!/usr/bin/env python3
"""Minimal Appium W3C helper (stdlib only) for XCUITest sessions.

Session id is kept in <state dir>/session.json so separate invocations share it.

Environment:
  APPIUM_URL / APPIUM_PORT   server (default http://127.0.0.1:4723)
  IOS_QA_UDID                device udid (optional)
  IOS_QA_BUNDLE_ID           app to launch (optional; omit to attach to the springboard)
  WDA_BUNDLE_ID              updatedWDABundleId (optional)
  IOS_QA_STATE_DIR           state dir (default $TMPDIR/ios-qa-state)
  QA_EVIDENCE_DIR            evidence dir (default ./evidence/ios)
  IOS_QA_EXTRA_CAPS          JSON object merged into capabilities (optional)
"""
import argparse
import base64
import json
import os
import sys
import tempfile
import time
import urllib.error
import urllib.request
from pathlib import Path

BASE = os.environ.get("APPIUM_URL") or "http://127.0.0.1:%s" % os.environ.get("APPIUM_PORT", "4723")
STATE_DIR = Path(os.environ.get("IOS_QA_STATE_DIR") or Path(tempfile.gettempdir()) / "ios-qa-state")
SESSION_FILE = STATE_DIR / "session.json"
EVIDENCE = Path(os.environ.get("QA_EVIDENCE_DIR", "evidence/ios"))


def http(method, path, body=None, timeout=120):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(BASE + path, data=data, method=method,
                                 headers={"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode(errors="replace")[:500]
        raise SystemExit("HTTP %s on %s %s: %s" % (exc.code, method, path, detail))
    except urllib.error.URLError as exc:
        raise SystemExit("cannot reach Appium at %s: %s" % (BASE, exc.reason))


def sid():
    if not SESSION_FILE.exists():
        raise SystemExit("no session; run 'create' first")
    return json.loads(SESSION_FILE.read_text())["sessionId"]


def stamp(name, ext):
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    return EVIDENCE / ("%s-%s.%s" % (time.strftime("%Y%m%dT%H%M%S"), name, ext))


def cmd_create(_):
    caps = {"platformName": "iOS", "appium:automationName": "XCUITest",
            "appium:newCommandTimeout": 300}
    for env, cap in (("IOS_QA_UDID", "appium:udid"), ("IOS_QA_BUNDLE_ID", "appium:bundleId"),
                     ("WDA_BUNDLE_ID", "appium:updatedWDABundleId")):
        if os.environ.get(env):
            caps[cap] = os.environ[env]
    caps.update(json.loads(os.environ.get("IOS_QA_EXTRA_CAPS", "{}")))
    res = http("POST", "/session", {"capabilities": {"alwaysMatch": caps}})
    value = res.get("value", {})
    session_id = value.get("sessionId") or res.get("sessionId")
    if not session_id:
        raise SystemExit("unexpected response: %s" % json.dumps(res)[:300])
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    SESSION_FILE.write_text(json.dumps({"sessionId": session_id}))
    print(session_id)


def cmd_close(_):
    http("DELETE", "/session/%s" % sid())
    SESSION_FILE.unlink(missing_ok=True)
    print("closed")


def cmd_screenshot(args):
    res = http("GET", "/session/%s/screenshot" % sid())
    out = Path(args.out) if args.out else stamp(args.name, "png")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(base64.b64decode(res["value"]))
    print(out)


def cmd_source(args):
    res = http("GET", "/session/%s/source" % sid())
    out = Path(args.out) if args.out else stamp(args.name, "xml")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(res["value"])
    print(out)


def find(strategy, selector):
    res = http("POST", "/session/%s/element" % sid(), {"using": strategy, "value": selector})
    return list(res["value"].values())[0]


def cmd_tap(args):
    if args.id:
        el = find("accessibility id", args.id)
    elif args.predicate:
        el = find("-ios predicate string", args.predicate)
    else:
        raise SystemExit("give --id or --predicate")
    http("POST", "/session/%s/element/%s/click" % (sid(), el))
    print("tapped")


def cmd_swipe(args):
    # W3C pointer actions; coordinates are screen points.
    actions = [{"type": "pointer", "id": "finger", "parameters": {"pointerType": "touch"},
                "actions": [
                    {"type": "pointerMove", "duration": 0, "x": args.x1, "y": args.y1},
                    {"type": "pointerDown", "button": 0},
                    {"type": "pointerMove", "duration": args.duration, "x": args.x2, "y": args.y2},
                    {"type": "pointerUp", "button": 0}]}]
    http("POST", "/session/%s/actions" % sid(), {"actions": actions})
    http("DELETE", "/session/%s/actions" % sid())
    print("swiped")


def cmd_type(args):
    el = find("accessibility id", args.id)
    if args.clear:
        http("POST", "/session/%s/element/%s/clear" % (sid(), el))
    http("POST", "/session/%s/element/%s/value" % (sid(), el), {"text": args.text})
    print("typed")


def cmd_alert(args):
    base = "/session/%s/alert/" % sid()
    if args.action == "text":
        print(http("GET", base + "text").get("value"))
    else:
        http("POST", base + args.action)
        print(args.action)


def build_parser():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("create", help="create a session from env").set_defaults(fn=cmd_create)
    sub.add_parser("close", help="close the stored session").set_defaults(fn=cmd_close)
    s = sub.add_parser("screenshot", help="save a PNG into the evidence dir")
    s.add_argument("--name", default="screen"); s.add_argument("--out")
    s.set_defaults(fn=cmd_screenshot)
    s = sub.add_parser("source", help="save the UI hierarchy XML")
    s.add_argument("--name", default="source"); s.add_argument("--out")
    s.set_defaults(fn=cmd_source)
    s = sub.add_parser("tap", help="tap by accessibility id or iOS predicate")
    s.add_argument("--id"); s.add_argument("--predicate")
    s.set_defaults(fn=cmd_tap)
    s = sub.add_parser("swipe", help="swipe between two points")
    for n in ("x1", "y1", "x2", "y2"):
        s.add_argument(n, type=int)
    s.add_argument("--duration", type=int, default=400, help="ms")
    s.set_defaults(fn=cmd_swipe)
    s = sub.add_parser("type", help="type text into an element found by accessibility id")
    s.add_argument("--id", required=True); s.add_argument("--text", required=True)
    s.add_argument("--clear", action="store_true")
    s.set_defaults(fn=cmd_type)
    s = sub.add_parser("alert", help="handle a native alert")
    s.add_argument("action", choices=["text", "accept", "dismiss"])
    s.set_defaults(fn=cmd_alert)
    return p


def main():
    args = build_parser().parse_args()
    args.fn(args)


if __name__ == "__main__":
    sys.exit(main())
