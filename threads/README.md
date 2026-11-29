# Threads

A thread is a problem that spans several sessions: a bug that keeps coming back, a fix that waits on the user, a
migration done in stages. Session files say what one session did; a thread file says where the whole effort stands.

- One file per thread: `threads/<slug>.md`. Frontmatter: `title`, `status` (`open` / `closed`), `started`, `sessions`
  (every session that touched it, in order).
- Body: **Current understanding** (rewrite it as it changes), **Timeline** (one line per session, append only),
  **Next step**.
- A session that works on a thread adds itself to `sessions:` and the timeline, and lists the thread under
  `threads:` in its own session file's frontmatter.
- Start one when a problem has outlived a session, or when the user reports something a past session already
  looked at. Close it (`status: closed`, plus a closing timeline line) once the fix is verified; don't delete it.
- The SessionStart hook lists every open thread, so the next agent sees them before starting.
