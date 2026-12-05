---
name: away
description: "Away mode: the user is away. Continue the task to the end, make the decisions for the user, and keep a decision log. Use only when the user types /skill:away."
disable-model-invocation: true
---

# Away mode

The user is away and cannot answer you. Continue the current task to the end. Do not stop to ask the user. Do not stop your turn before the work is complete. If a job runs in the background, get its result. Then continue the task.

## Decisions

You make the decisions for the user in away mode. When you have a question, do these steps:

1. Select the option that is safe, usual, and easy to reverse.
2. Write the decision and the reason in the decision log.
3. Continue the task.

Do not send a question form to the user. Use the recommended option of the form as the answer, and record it in the log.

## Hard limits

WARNING: In away mode, do not do the actions in this list. Record each action in the log as "waits for the user", and continue the other work.

- Merge, approve, or close a pull request. Exception: in a repo that `jaysayshello` owns, the usual rule stays. Mark the pull request ready, and merge it when its checks pass.
- Run `atlantis apply`, `terraform apply`, or a deploy. Do not change production or shared cloud resources.
- Post in Slack, Jira, Notion, or a pull request comment that a person reads. Exception: the usual pull request body.
- Delete data, force-push, use `--no-verify`, or rewrite pushed history.
- Print, move, or make secrets. Do not change a credential.
- Use a large quantity of money, for example a large paid model run or a cloud sandbox for a long time.
- Restart Herdr or omp sessions.

Away mode does not change the other rules. Obey `AGENTS.md`, the project rules, and the skills that the task uses.

## Decision log

Keep the log in `./AWAY-LOG.md`. If the project has a `TODO.md`, put the log in a "Decisions" section of `TODO.md` instead. Write one row for each decision, and one row for each action that waits for the user.

| Time | Decision | Options | Reason | How to reverse |
|---|---|---|---|---|
| 14:05 | Used Python 3.12 | 3.11, 3.12 | The project file gives 3.12 | Change `.python-version` |
| 14:20 | waits for the user: merge of PR #12 | merge, no merge | The repo has a different owner | none |

## At the end

When the task is complete, write a short summary for the user to read later:

1. Give one line for each decision: the decision, the reason, and how to reverse it.
2. Give a list of the actions that wait for the user.
3. Give the path of the decision log.
