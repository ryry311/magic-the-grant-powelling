#!/usr/bin/env bash
# SessionStart hook — 1 Claude session = 1 session file = 1 commit.
#
# A "Claude session" runs from launch to /exit. /clear and /compact are
# context resets inside it and keep writing to the same file. Each live session
# has a pointer .claude/current-sessions/<session_id> (gitignored) naming its
# file, so concurrent sessions don't collide. /clear issues a new session_id,
# so the SessionEnd hook parks the old pointer as _handoff and we adopt it here.
# SessionEnd removes the pointer after committing; the next launch starts fresh.
#
# Injects the current file plus the previous session file as context so the
# new agent starts with the handoff already in hand.
set -uo pipefail

input=$(cat)
src=$(printf '%s' "$input" | jq -r '.source // "unknown"' 2>/dev/null || echo unknown)
sid=$(printf '%s' "$input" | jq -r '.session_id // "unknown"' 2>/dev/null || echo unknown)
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // ""' 2>/dev/null || echo)

repo=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$repo" || exit 0
source .claude/hooks/sessions_lib.sh

sessions_dir="sessions"
template=".claude/session-template.md"
pointers=".claude/current-sessions"
pointer="$pointers/$sid"
handoff="$pointers/_handoff"

mkdir -p "$sessions_dir" "$pointers"

file=""
if [[ -f "$pointer" ]]; then
  file=$(head -n 1 "$pointer")
  [[ -f "$file" ]] || file=""
fi
# After /clear (new session_id) or /compact: adopt the file the old id parked.
# Only a fresh handoff counts — a stale one is from a session that died mid-clear.
if [[ -z "$file" && ( "$src" == clear || "$src" == compact ) && -f "$handoff" ]] \
   && (( $(date +%s) - $(stat -f %m "$handoff") < 300 )); then
  file=$(head -n 1 "$handoff")
  [[ -f "$file" ]] && printf '%s\n' "$file" > "$pointer" || file=""
fi
rm -f "$handoff"

created=0
if [[ -z "$file" ]]; then
  today=$(date +%F)
  file=$(next_session_file "$sessions_dir")
  num=$(basename "$file" .md); num=${num#"${today}_"}
  if [[ -f "$template" ]]; then
    sed -e "s/{{DATE}}/$today/g" -e "s/{{TIME}}/$(date +%H:%M)/g" -e "s/{{N}}/$num/g" "$template" > "$file"
  else
    printf -- '---\ndate: %s\nsummary:\nmodel:\n---\n\n# Session Notes — %s\n' "$today" "$today" > "$file"
  fi
  printf '%s\n' "$file" > "$pointer"
  created=1
fi

# Most recent session file other than the current one.
prev=$(sessions_sorted "$sessions_dir" | grep -vxF "$file" | tail -n 1)

ctx=$(
  printf '# Session workflow for this repo (ENFORCED BY HOOKS)\n\n'
  printf 'One Claude session (launch → `/exit`) = one `sessions/<date>_<nn>.md` (the day'"'"'s n-th session) = one git commit.\n\n'
  printf -- '- **This session'"'"'s file is `%s`.** ' "$file"
  if (( created )); then
    printf 'It was just created from the template.\n'
  elif [[ "$src" == clear || "$src" == compact ]]; then
    printf 'It already has content from earlier in this same session (before `/%s`). Append to it, do not overwrite it.\n' "$src"
  else
    printf 'It already has content from earlier in this session. Append to it, do not overwrite it.\n'
  fi
  # Other live (or crashed) sessions: their work shares the working tree.
  others=$(for f in "$pointers"/*; do
             [[ -f "$f" && "$f" != "$pointer" && "$f" != "$handoff" ]] && head -n 1 "$f"
           done | sort -u)
  if [[ -n "$others" ]]; then
    printf -- '- **Other sessions have uncommitted files:** %s. Either another Claude session is running here, or one died without `/exit`. Do not write to their files. Their code changes share this working tree and will be swept into whichever session exits first.\n' \
      "$(printf '%s' "$others" | sed 's/.*/`&`/' | paste -sd, - | sed 's/,/, /g')"
  fi
  printf -- '- Its pointer is `%s`.\n' "$pointer"
  printf -- '- **Maintain it as you work**, not just at the end. It is the only context the next agent gets.\n'
  printf -- '- **Fill the `summary:` frontmatter field.** The SessionEnd hook uses it verbatim as the commit subject.\n'
  printf -- '- **Run `/wrap` before the user exits — and run it yourself (Skill tool, `wrap`) once the work is done:** the ask is finished and verified (nothing still queued or waiting for the user to check), nothing is pending or running, and the user has replied since your final report — never report and wrap in the same turn. On `/exit` a hook runs `git add -A`, commits, and pushes. `/clear` does NOT commit — it is a free context reset that keeps writing to the same file.\n\n'
  printf '## Current contents of `%s`\n\n' "$file"
  printf '```markdown\n'
  cat "$file"
  printf '\n```\n'
  if [[ -n "$prev" ]]; then
    printf '\n## Previous session — `%s`\n\n' "$prev"
    printf '```markdown\n'
    cat "$prev"
    printf '\n```\n'
  else
    printf '\nNo previous session file found — this is the first session.\n'
  fi
  open_threads=$(grep -l '^status: open' "$repo"/threads/*.md 2>/dev/null)
  if [[ -n "$open_threads" ]]; then
    printf '\n## Open threads (`threads/`, multi-session problems — read the file before touching its topic)\n\n'
    for t in $open_threads; do
      printf -- '- `threads/%s` — %s\n' "$(basename "$t")" "$(sed -n 's/^title: //p' "$t" | head -1)"
    done
  fi
  printf '\n(SessionStart source: %s)\n' "$src"
)

jq -n --arg ctx "$ctx" \
  '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:$ctx}}'
