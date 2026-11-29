---
date: {{DATE}}
started: {{TIME}}
summary:
model:
threads:
---

# Session Notes — {{DATE}} #{{N}}

<!--
  One Claude session (launch -> /exit) = one session file = one commit.
  /clear and /compact keep writing to this same file.
  Fill `summary:` above with a single imperative line (<=60 chars ideally).
  The SessionEnd hook uses it as the commit subject: "{{DATE}}_{{N}}: <summary>".
  Keep this file current AS YOU WORK, not just at the end.
-->

## What was built / changed

<!-- Per file or per feature. Include the decisions and the numbers, not just the names. -->

## State at end of session

<!-- Concrete observable state: counts, what's deployed, what's running. -->

## Decisions made

<!-- Choices a future agent would otherwise re-litigate, and why they went that way. -->

## Open threads

<!-- Unfinished work and unanswered questions. Be specific about what's blocked on what. -->

## Preferences / rules to honor

<!-- Standing instructions from the user surfaced this session. -->

## Next-session opener

<!-- A paragraph the next agent can act on immediately. -->
