# magic-the-grant-powelling

Magic: The Gathering collection: binder (`collection/`), cards app (`christmas/`, gitignored until after Christmas; faces rendered by a local Card Conjurer mirror in `christmas/cc/`), custom cards, `mtg.md`. Served by nayr on http://localhost:8885; files in `.writable` are saved from the page (the server reads `.writable` only at startup: `launchctl kickstart -k gui/$UID/com.ryan.web.magic-the-grant-powelling`). Binder: 3 views — decks editor (home), vintage cube editor, collection editor (seeded by `scripts/ingest_tcgplayer.py`, which overwrites page edits).

<!-- session-kit: installed from ~/Repos/nayr/claude/session-kit (install.sh); edit it there, not here -->
## Session workflow — 1 Claude session = 1 file = 1 commit

This repo's history is a session journal (same workflow as `~/Repos/trask`). Each Claude session — launch to
`/exit` — produces exactly one commit, whose companion is one `sessions/<date>_<nn>.md` (nn = the day's session
number, two digits, from 01). Commit subject `<date>_<nn>: <summary>`, trailer `Session: <date>_<nn>`.

**Your obligations as the agent:**

1. **Read this session's file and the previous session's file first.** The SessionStart hook injects both — that
   is your handoff. Trust it over your guesses about repo state, but verify specifics against the code.
2. **Maintain this session's file as you work**, not at the end. If the session dies, that file is all the next
   agent gets.
3. **Append, never overwrite.** `/clear` and `/compact` continue the *same* session and file.
4. **Write only to your own session file.** Other open sessions' files are listed at start; their code changes
   share the working tree and are committed by whichever session exits first.
5. **Fill the `summary:` frontmatter field.** It becomes the commit subject verbatim.
6. **`/wrap` finalizes and exits** (`.claude/commands/wrap.md`): checklist, then SIGHUP to its `claude` process →
   the SessionEnd hook commits + pushes, then the iTerm tab closes. Plain `/exit` still works.
7. **`/wrap` yourself when you think you're done** — but never in the same turn as your final report: report,
   wait for the user's reply, and wrap only once they've answered and nothing new came up. Never wrap mid-task,
   after asking the user something, or while a result is unverified.
8. **`/pause` parks unfinished work and wraps** (`.claude/commands/pause.md`): what was found, ruled out, open
   questions and the next step go into a `threads/` file plus a todo pointer.
9. **`/kill` abandons the goal and wraps** (`.claude/commands/kill.md`): undo this session's
   work toward it, record what was tried and why it failed in the session file, close any thread, drop its todos.

**Hooks** (`.claude/hooks/`, wired in `.claude/settings.json`):

| Event | Behavior |
|---|---|
| `SessionStart` | Creates the next `sessions/<date>_<nn>.md` from `.claude/session-template.md` (or adopts this session's file after `/clear`), and injects it, other open sessions' files, the previous session file and open threads. |
| `SessionEnd` (`/exit`, `/wrap`) | `git add -A` minus other open sessions' notes → commit → `git push` (rejected → `pull --rebase`, retry; no remote → local only). Logs to `.claude/session-end.log`. |
| `SessionEnd` (`/clear`, `/compact`) | No commit; hands the session file to the next SessionStart. |

The exit hook takes **everything** `git add -A` sweeps up: anything that must never be committed goes in
`.gitignore`. Hook output is invisible; when a commit or push seems missing, read `.claude/session-end.log`.

**Threads — `threads/`.** A problem spanning several sessions gets `threads/<slug>.md` (conventions:
`threads/README.md`). Open ones are listed at session start; read the file before working on its topic, add your
session to it, and list the slug under `threads:` in your session file.

**Open work — `TODO.md`.** The living list of what's left. "Save a note for later" or deferred work goes there;
tick and delete items when done. Session files record what happened; `TODO.md` records what's left.
<!-- /session-kit -->
