#!/usr/bin/env bash
# SessionEnd hook — 1 Claude session = 1 session file = 1 commit.
#
# On /exit or logout: git add -A, commit using the current session file's
# summary as the subject, push, and drop this session's pointer
# (.claude/current-sessions/<session_id>) so the next launch starts a new file.
# On /clear and /compact (context resets inside the same session) it only parks
# the pointer as _handoff for the SessionStart hook that follows. Hook output is never shown to the user or the model, so
# everything is logged to .claude/session-end.log.
set -uo pipefail

# Never hang waiting on a credential prompt — no TTY here.
export GIT_TERMINAL_PROMPT=0
export GIT_ASKPASS=/usr/bin/true

input=$(cat)
reason=$(printf '%s' "$input" | jq -r '.reason // "other"' 2>/dev/null || echo other)
sid=$(printf '%s' "$input" | jq -r '.session_id // "unknown"' 2>/dev/null || echo unknown)

repo=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$repo" || exit 0
source .claude/hooks/sessions_lib.sh

mkdir -p .claude
log=".claude/session-end.log"
say() { printf '[%s] %s\n' "$(date +'%F %T')" "$1" >> "$log"; }

say "--- SessionEnd (reason=$reason, session=$sid) ---"

pointers=".claude/current-sessions"
pointer="$pointers/$sid"

case "$reason" in
  clear|compact)
    [[ -f "$pointer" ]] && mv -f "$pointer" "$pointers/_handoff"
    say "skip: '$reason' is a context reset, not end of session (pointer handed off)"
    exit 0 ;;
esac

# Exclude our own log: say() above already touched it, and if it ever becomes
# tracked an unguarded check would make every exit commit itself in a loop.

if [[ -z "$(git status --porcelain -- . ':(exclude).claude/session-end.log')" ]]; then
  say "skip: working tree clean, nothing to commit"
  rm -f "$pointer"
  exit 0
fi

file=""
[[ -f "$pointer" ]] && file=$(head -n 1 "$pointer")
if [[ -z "$file" ]]; then
  # No pointer (hooks predate it, or it was deleted): newest session file.
  # May pick another live session's file — logged so it can be spotted.
  file=$(sessions_sorted sessions | tail -n 1)
  say "warning: no $pointer — falling back to ${file:-<none>}"
fi

# A session that never wrote anything (e.g. a resume that was exited straight away)
# leaves the bare template behind. Delete it rather than commit an empty journal entry.
template=".claude/session-template.md"
if [[ -f "$file" && -f "$template" ]]; then
  d=$(sed -n 's/^date: //p' "$file" | head -n 1)
  t=$(sed -n 's/^started: //p' "$file" | head -n 1)
  num=$(basename "$file" .md); num=${num#"${d}_"}
  if cmp -s "$file" <(sed -e "s/{{DATE}}/$d/g" -e "s/{{TIME}}/$t/g" -e "s/{{N}}/$num/g" "$template"); then
    git ls-files --error-unmatch -- "$file" >/dev/null 2>&1 || { rm -f "$file"; say "removed untouched $file"; }
    if [[ -z "$(git status --porcelain -- . ':(exclude).claude/session-end.log')" ]]; then
      say "skip: nothing but an empty session file, nothing to commit"
      rm -f "$pointer"
      exit 0
    fi
  fi
fi

# "2026-10-06_06.md" (or a stray old "SESSION_2026-09-30_1415.md") -> id "2026-10-06_06", date "2026-10-06".
# The commit subject starts with the id: "2026-10-06_06: <summary>" (user, 2026-10-06).
id=$(basename "${file:-SESSION_$(date +%F).md}" .md); id="${id#SESSION_}"
day="${id:0:10}"

summary=""
if [[ -f "$file" ]]; then
  # Read `summary:` from the YAML frontmatter block only.
  summary=$(awk '
    NR==1 && $0=="---" { infm=1; next }
    infm && /^---[[:space:]]*$/ { exit }
    infm && /^summary:/ { sub(/^summary:[[:space:]]*/, ""); print; exit }
  ' "$file")
  summary="${summary%\"}"; summary="${summary#\"}"
  summary="${summary%\'}"; summary="${summary#\'}"
else
  say "warning: $file does not exist"
fi

if [[ -z "$summary" ]]; then
  summary="session notes (no summary written)"
  say "warning: no 'summary:' in $file frontmatter — using fallback subject"
fi

if ! git add -A; then
  say "ERROR: git add -A failed; nothing committed"
  exit 0
fi

# Other live sessions' notes files belong to their own commits. (Their code
# changes cannot be told apart from ours and are swept in.)
for f in "$pointers"/*; do
  [[ -f "$f" && "$f" != "$pointer" && "$f" != "$pointers/_handoff" ]] || continue
  other=$(head -n 1 "$f")
  [[ -n "$other" && "$other" != "$file" ]] || continue
  git reset -q -- "$other" 2>/dev/null && say "left $other unstaged (session $(basename "$f") still open)"
done

msg=$(printf '%s: %s\n\nSession: %s\nCo-Authored-By: Claude <noreply@anthropic.com>\n' \
      "$id" "$summary" "$id")

if git commit -m "$msg" >> "$log" 2>&1; then
  say "committed $(git rev-parse --short HEAD): $id: $summary"
  rm -f "$pointer"
else
  say "ERROR: git commit failed (see above); working tree left staged"
  exit 0
fi

if ! git remote get-url origin >/dev/null 2>&1; then
  say "no 'origin' remote — commit is local only"
  exit 0
fi

say "pushing to origin..."
# A commit made on github.com (user, 2026-10-06) rejects the push as non-fast-forward;
# rebase onto it and retry. A conflicting rebase is aborted, leaving the commit local.
pushed=0
if git push -q >> "$log" 2>&1; then
  pushed=1
elif git pull -q --rebase --autostash >> "$log" 2>&1 && git push -q >> "$log" 2>&1; then
  pushed=1; say "rebased onto origin and retried"
else
  git rebase --abort >> "$log" 2>&1 || true
fi
if (( pushed )); then
  say "pushed to $(git rev-parse --abbrev-ref '@{u}' 2>/dev/null || echo origin)"
else
  say "ERROR: git push failed — commit is LOCAL ONLY. Run 'git push' manually."
fi

exit 0
