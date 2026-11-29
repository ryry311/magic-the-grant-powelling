#!/usr/bin/env bash
# Close the iTerm session (tab; the window too if it was the last tab) that ran
# Claude process PID, once that process has exited — i.e. after the SessionEnd
# hook has committed and pushed. Used by /wrap (user, 2026-10-14: "make /wrap
# also close the iterm window when done"). Start it detached, before the SIGHUP:
#
#   perl -MPOSIX -e 'setsid; exec @ARGV' .claude/hooks/close_iterm_session.sh PID "$ITERM_SESSION_ID" </dev/null >/dev/null 2>&1 &
#
# ITERM_SESSION_ID is "w3t0p0:<uuid>"; the uuid is the AppleScript session id.
set -u
pid=$1
uuid=${2#*:}
[[ -n "$uuid" ]] || exit 0

# The SessionEnd hook may take up to its 180 s timeout (push + rebase retry).
for _ in $(seq 1 400); do
  kill -0 "$pid" 2>/dev/null || break
  sleep 0.5
done
kill -0 "$pid" 2>/dev/null && exit 0   # still running: leave the window alone

osascript - "$uuid" <<'EOF' >/dev/null 2>&1
on run argv
  set target to item 1 of argv
  tell application "iTerm2"
    repeat with w in windows
      repeat with t in tabs of w
        repeat with s in sessions of t
          if (id of s as text) is target then
            close s
            return
          end if
        end repeat
      end repeat
    end repeat
  end tell
end run
EOF
