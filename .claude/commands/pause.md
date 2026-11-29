---
description: Park the problem in progress for later — write everything learned and every pending question into a thread + the todo file, then /wrap. The user types /pause when they'll deal with it later.
argument-hint: "[note — e.g. what to try first next time]"
---

The user typed `/pause`: "ill deal with this later". The current problem is **not** done, and that's fine — stop
working on it, park it so a future session can pick it up cold, and end this session.

Don't do any more diagnosis or fixing, and don't wait for answers to questions you asked. Unanswered questions get
parked along with everything else. `$ARGUMENTS`, if given, is the user's note: record it word for word.

1. **Park it in a thread.** If an open thread in `threads/` already covers this problem, update that one: add
   this session to `sessions:`, rewrite *Current understanding*, and append a Timeline line ending "— paused by
   user". Otherwise create `threads/<slug>.md` following `threads/README.md`, with `status: open`. Either way it
   must hold:
   - **Symptom**, in the user's words, with the date.
   - **Checked, fine**: each thing ruled out, with the numbers, so nobody redoes it.
   - **Not checked yet, and why**: e.g. blocked on an app being open, on hardware, or on the user.
   - **Questions waiting on the user**: verbatim, marked unanswered.
   - **Next step**: the first concrete command or question for whoever picks it up.

2. **Add a todo item** (`TODO.md`, or whatever `CLAUDE.md` names) under the right heading: one or two lines,
   dated, pointing at the thread (`threads/<slug>.md`). Don't duplicate the thread's contents in it.

3. **Session file**: put the slug under `threads:` in the frontmatter. Under *Open threads*, write "paused by
   user" and link the thread.

4. **Run `/wrap`** (Skill tool, `wrap`). It finalizes the session file and exits. This overrides the "don't wrap
   with a question pending" rule: pausing *is* the user's answer. Begin the wrap report with one line naming the
   thread file, so the user knows where it's parked.

If there's nothing in progress to park, say so and just `/wrap`.
