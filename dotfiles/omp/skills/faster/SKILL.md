---
name: faster
description: Strip the overhead the agent has added for itself during the current session (self-imposed working habits, process todos, rule/context files it wrote), keeping only what the user explicitly asked for or what prevents real breakage, then resume the task. Invoked by the user with /faster.
disable-model-invocation: true
---

# Faster

The user typed `/faster` because the session has picked up process that you invented for yourself. Each extra check, re-read, confirmation question, or bookkeeping todo costs a round trip, and over a long session they compound until the actual task crawls. The user wants the task finished with the least ceremony that is still correct. Your job: find the rules you added, drop every one that isn't strictly required, say what you dropped, and get back to work.

## What counts as a rule you added

Look back over this session. If earlier turns were compacted, check the session transcript too. Collect anything *you* introduced that now shapes how you work:

1. **Working habits** you announced or fell into. Examples: "I'll run the full suite after every edit", re-reading files to confirm edits landed, extra review or verification passes, spawning reviewers, asking for confirmation before routine steps, posting progress summaries, printing intermediate state.
2. **Todo items** you added that are process rather than deliverables. Examples: "re-verify X", "double-check callers again", "write summary", and scope the user never asked for.
3. **Rule or context files** you created or edited this session that the harness loads as instructions: `RULES.md`, `.omp/rules/*.md`, lines in `AGENTS.md` / `CLAUDE.md`, and similar.

These are out of scope because you didn't add them: rules the user wrote, the system prompt and harness rules, and skills. Leave them alone even if they slow things down.

## The keep test

Keep an item only if at least one of these holds:

- **The user explicitly asked for it.** You can point to the message. A preference you inferred doesn't count.
- **Dropping it risks a correctness or safety failure.** Examples: data loss, an unguarded destructive command, handing back code that was never checked, a broken build, leaked secrets.

Everything else goes. Scope matters: if the user asked for "tests pass before you're done", one final test run satisfies it. A test run after every edit is your own addition and goes. When unsure, ask yourself: "if this were gone, would the user ever get a worse result?" If not, drop it.

## How to drop each kind

- **Habits:** stop doing them. Naming them in the report is the commitment.
- **Todos:** remove them with the todo tool.
- **Files:** if you created the file this session, delete it. If you edited a file that already existed, revert only the lines you added and leave the user's content untouched. In a git repo, `git diff` shows which lines are yours. If you can't tell which lines are yours, keep them and say so.

## Report, then continue

Send one short message in this shape:

```
Dropping:
- <item>: <why it isn't required>
Keeping:
- <item>: <user asked (quote or turn) / prevents <failure>>
```

Leave out the `Keeping:` section if it's empty. If you found nothing to drop, say "Nothing to drop" and move on.

Then carry on with the task that was in progress, under the trimmed rules, in the same turn. Don't wait for a reply. The user asked for speed, not a discussion. Dropped habits stay dropped for the rest of the session unless the user asks for them again.
