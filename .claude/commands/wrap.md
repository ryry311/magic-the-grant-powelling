---
description: Finalize this session's sessions/<date>_<nn>.md handoff file, then exit so the exit hook commits it. Invoke it yourself only after the user has replied to your final report and the result is verified, nothing pending or queued.
---

Run by the user, or by you on your own once the session's work is done: the ask is finished and verified, no
question to the user is pending, nothing is still running.

**Self-wrap gate.** If the user didn't type /wrap, stop and don't run this unless all of these hold:
- The user has **replied since your final report**. Never report and wrap in the same turn.
- The result is **verified**. Nothing is still queued, running, or waiting to be checked.
- If the session deleted or rewrote something the user cares about, the user has **seen the result** (or the change
  list).

Finalize this session's file. This is the handoff to the next session's agent — the only
context it gets beyond the code itself.

1. Open this session's file — the SessionStart context names it and its pointer under
   `.claude/current-sessions/`. Don't touch other open sessions' files listed there.
   Read it first; **append and revise, never overwrite** — context before a `/clear` in
   this same session, or an earlier session that never reached `/exit`, may have written it.

2. Review what actually happened this session before writing. Do not rely on recall:
   - `git status --porcelain` and `git diff` for uncommitted work
   - `git log --oneline -10` for what already landed
   - Re-read files you changed if you are unsure what the final state is

3. Fill in every section that has content to report. Delete the HTML comment hints as
   you fill each one. Drop sections that are genuinely empty rather than writing "N/A".
   - **What was built / changed** — per file or per feature, with the decisions and the
     concrete numbers, not just the names.
   - **State at end of session** — observable state a future agent can verify against.
   - **Decisions made** — and *why*, so they are not re-litigated next session.
   - **Open threads** — what is unfinished, what is blocked, on what.
   - **Preferences / rules to honor** — standing instructions the user gave this session.
     If one is durable, also write it to auto-memory.
   - **Next-session opener** — a paragraph the next agent can act on cold.

4. Set the frontmatter:
   - `summary:` — one imperative line, ideally under 60 characters. **The SessionEnd hook
     uses this verbatim as the commit subject** (`<date>_<nn>: <summary>`). If it is blank the
     commit lands as "no summary written", so do not leave it empty.
   - `model:` — the model that ran this session.
   - leave `date:` / `started:` as the hook wrote them.

5. **Review and update `CLAUDE.md`, the todo file and `README.md` — every wrap.** For `CLAUDE.md` and
   `README.md`: check every tool, flag, rule, path and count this session added, changed or removed, and fix
   the text. Don't pad them with session history. Say in the report what changed.

   **Every other doc the session's changes touch, too.** Go through `git diff --stat` and, for each changed
   file or behaviour, fix the docs that describe it (design docs, docstrings and usage lines,
   `.claude/skills/*/SKILL.md`). `grep -rn <name>` over the repo's docs finds the stale mentions.

   **The todo file** (`TODO.md`, or whatever `CLAUDE.md` names). Read it in full against what this session
   did. Delete items that are done, rewrite items whose facts changed, add anything deferred or newly asked
   for, and drop references to files that no longer exist. Date the new context inside each item. The todo
   file says what's left; the session file says what happened. Say in the report what changed in it.

6. Report back to the user: the `summary:` line you chose, the list of files that
   will be swept into the commit (`git status --porcelain`), and what changed in the docs.
   If anything in that list plainly should not be committed (secrets, large binaries,
   scratch output), add it to `.gitignore` before step 7 and say so — the hook runs
   `git add -A` and will take everything.

7. **Then exit the session yourself.** Write the step-6 report as text first; it is the last thing the user
   sees. Then, as your final tool call, send SIGHUP to this session's `claude` process, the same signal a
   closed terminal tab sends. The SessionEnd hook then commits and pushes as on `/exit` (logged as
   `reason=other`, which commits like any non-clear reason):

   ```bash
   p=$$; while [ "$p" -gt 1 ]; do
     if [ "$(ps -o comm= -p "$p")" = claude ]; then
       [ -n "${ITERM_SESSION_ID:-}" ] && perl -MPOSIX -e 'setsid; exec @ARGV' \
         .claude/hooks/close_iterm_session.sh "$p" "$ITERM_SESSION_ID" </dev/null >/dev/null 2>&1 &
       kill -HUP "$p"; break
     fi
     p=$(ps -o ppid= -p "$p" | tr -d ' ')
   done
   ```

   The detached `close_iterm_session.sh` waits for `claude` to exit (i.e. for the hook's commit + push),
   then closes this iTerm tab — the window too, if it was its last tab. Outside iTerm it is skipped. Skip
   this whole step only if the user said something like "wrap but don't exit".

Do not commit yourself. The SessionEnd hook commits and pushes when the session ends.
