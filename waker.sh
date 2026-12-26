#!/usr/bin/env bash
# Keep the sandbox reachable. Runs OUTSIDE the sandbox (GitHub Actions or any
# host with the instabox CLI + an API key).
#
# Three things can have happened since the last run, so handle all three:
#   running  -> an exec counts as terminal use and resets the 30-min idle timer
#   paused   -> wake (memory and processes are preserved)
#   stopped  -> start (the free plan caps a run at maxRunMinutes, then it stops;
#               a stop ends every process, but hermes-gateway.service is enabled,
#               so Hermes comes back on boot)
set -uo pipefail

ID="${INSTABOX_MACHINE:-sanjay}"
LOG="${WAKER_LOG:-waker.log}"
ts="$(date -u +%FT%TZ)"

log() { printf '%s %s\n' "$ts" "$*" >> "$LOG"; }

state="$(instabox get "$ID" --json 2>/dev/null \
         | python3 -c 'import json,sys; print(json.load(sys.stdin).get("state","unknown"))' 2>/dev/null)"
state="${state:-unknown}"

case "$state" in
  running|starting)
    out="$(instabox exec "$ID" -- /bin/true 2>&1)"; rc=$?
    log "state=$state action=ping rc=$rc ${out//$'\n'/ }"
    exit $rc
    ;;
  paused|suspended|pausing)
    out="$(instabox wake "$ID" 2>&1)"; rc=$?
    log "state=$state action=wake rc=$rc ${out//$'\n'/ }"
    ;;
  stopped|stopping|unknown)
    out="$(instabox start "$ID" 2>&1)"; rc=$?
    log "state=$state action=start rc=$rc ${out//$'\n'/ }"
    ;;
  *)
    log "state=$state action=none (unhandled)"
    exit 0
    ;;
esac

# After a wake/start, one ping so the idle timer is definitely reset.
if [ "$rc" -eq 0 ]; then
  out2="$(instabox exec "$ID" -- /bin/true 2>&1)"; rc2=$?
  log "state=$state followup_ping rc=$rc2 ${out2//$'\n'/ }"
fi
exit "$rc"
