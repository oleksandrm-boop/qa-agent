#!/usr/bin/env bash
# Lock helpers for preflight-style scripts. Source this file; do not execute it.
#
# THE FD-INHERITANCE PITFALL
# --------------------------
# `exec 8>"$file"; flock -n 8` ties the lock to an open file description. Every
# child process forked afterwards inherits fd 8. If one child outlives the
# script (a background Appium server, a tunnel, a `sleep`), the lock stays held
# until that child dies, and the next run fails with "another preflight holds
# the lock" although no preflight is running.
#
# Fixes provided here:
#   1. qa_spawn_detached  - start a long-lived child with the lock fd closed
#                           (`8>&-` redirection).
#   2. qa_with_lock       - run a command under `flock` in a subshell so the lock
#                           is released when that subshell exits.
# Prefer (2) for short critical sections and always use (1) for daemons.

QA_LOCK_FD="${QA_LOCK_FD:-8}"

# qa_lock_acquire <lockfile> [timeout-seconds]
# Opens the lock file on QA_LOCK_FD (via eval, since the fd number is dynamic)
# and takes an exclusive lock. Returns 1 if the lock is not obtained in time.
qa_lock_acquire() {
  local file="$1" timeout="${2:-0}"
  mkdir -p "$(dirname "$file")"
  eval "exec ${QA_LOCK_FD}>\"\$file\""
  if ! flock -w "$timeout" "$QA_LOCK_FD"; then
    echo "another process holds the lock: $file" >&2
    return 1
  fi
}

# qa_lock_release: close the lock fd in the current shell (releases the lock).
qa_lock_release() {
  eval "exec ${QA_LOCK_FD}>&-"
}

# qa_spawn_detached <logfile> <command...>
# Start a long-lived background process WITHOUT the lock fd. Prints the PID.
qa_spawn_detached() {
  local log="$1"
  shift
  # The dynamic fd number needs eval so the redirection is parsed after expansion.
  eval "nohup \"\$@\" >>\"\$log\" 2>&1 </dev/null ${QA_LOCK_FD}>&- &"
  echo $!
}

# qa_with_lock <lockfile> <timeout> <command...>
# Subshell form: the lock fd lives only inside the parentheses.
qa_with_lock() {
  local file="$1" timeout="$2"
  shift 2
  mkdir -p "$(dirname "$file")"
  (
    exec 9>"$file"
    flock -w "$timeout" 9 || { echo "lock busy: $file" >&2; exit 1; }
    # Child commands still inherit fd 9; close it for anything that must outlive us.
    "$@"
  )
}
