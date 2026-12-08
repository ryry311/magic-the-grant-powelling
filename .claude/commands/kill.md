---
description: Abandon the current goal for good — undo what this session did for it, record what was tried and why it failed, close any thread, then /wrap. The user types /kill when they're giving up on it (unlike /pause, nobody picks it back up).
argument-hint: "[why — the user's reason, if they give one]"
---

The user typed `/kill`: they're giving up on the current goal. It is **not** coming back, so don't
park it the way `/pause` would. Undo it, write down what happened so nobody repeats it blindly, and end the
session.

Stop now. No more fixing or diagnosing, no "one last try", and don't wait for answers to questions you asked.
`$ARGUMENTS`, if given, is the user's reason: record it word for word.

1. **Undo this session's work toward the goal.** Restore the repo to how it was before the mission started.
   - Remove the files this session created for the goal. Revert this session's edits to tracked files, **only
     the hunks you made**. The working tree can hold uncommitted changes from earlier or other open sessions:
     check `git diff` before reverting, and never use `git checkout -- <file>` or `git stash` on a file you only
     partly changed.
   - Undo side effects outside the repo: copied files (Desktop, Downloads), queued or installed profiles,
     launchd agents, symlinks, settings, installed packages, running processes. If you can't undo something
     yourself (it needs a password or a click), list it for the user instead of leaving it out.
   - Leave alone anything this session did that had nothing to do with the failed goal.

2. **Session file.** Add a `## Failed mission` section:
   - **Goal**: in the user's words.
   - **Tried**: each attempt and exactly where it got stuck (the error, the screen or dialog the user hit).
   - **Why it failed**: the real blocker as best you understand it, plus the user's reason if they gave one.
   - **Undone**: what was reverted or removed. **Left behind**: anything not undone, and why.
   - **If someone tries again**: the approach you'd avoid and the one you'd try instead, in a line or two.
   Set `summary:` to `Failed: <goal>` (≤60 chars). Under *Open threads* write "none — abandoned".

3. **Threads and todos.** If a thread in `threads/` covers this goal, add this session to `sessions:`, set
   `status: closed`, and append a Timeline line ending "— abandoned by user (/kill)". Don't delete the
   file. Delete any todo items for the goal. Don't create a new thread or todo item.

4. **Run `/wrap`** (Skill tool, `wrap`). This overrides the "don't wrap with a question pending" rule: giving up
   *is* the user's answer. Begin the wrap report with one line: what was abandoned and what (if anything) the user
   still has to undo by hand.

If no goal was in progress, say so and just `/wrap`.
