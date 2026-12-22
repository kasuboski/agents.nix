---
name: deliver-pr
description: >-
  Delegate implementation and validation to subagents and deliver a GitHub
  PR through CI and review. Use when asked to implement a GitHub issue or ticket,
  "complete this" or "finish this" with a clear implementation task in context,
  or deliver a PR for a task. Use only for end-to-end delivery, excluding requests
  limited to planning, review, local edits, or monitoring an existing PR.
---

# Deliver a PR

Own the PR from task intake through `$babysit-pr` handoff. Delegate all
implementation, integration fixes, and validation to Luna subagents at medium
reasoning effort. Set the scope, check the integrated diff and validation
evidence against the request, and manage the branch.

## Delegate the work

1. Read the issue or task, applicable repository instructions, and any existing
   work on the task. Identify the target branch and derive acceptance criteria
   from the request. Preserve existing user changes.
2. Give each subagent the issue or task context, acceptance criteria, base
   revision, scope, and expected validation. Give a small fix to one subagent.
   Split larger work by dependency and file ownership. Run independent work in
   parallel with isolated checkouts when supported. Sequence overlapping edits.
3. Ask each subagent what it implemented, how it validated the change, and what
   gaps remain. Handle GitHub writes and any further delegation yourself. When
   work spans multiple subagents, delegate validation of the combined change,
   including any checks required by the repository.

Select Luna at medium explicitly using the available delegation tool. In Codex,
use `gpt-6-luna` with `reasoning_effort: medium` where the native tool supports
those settings. In T3 Code, follow its orchestration instructions for tool
selection. When using `delegate_task`, discover the provider's Luna model and
medium option through `orchestrator_capabilities`. In Pi, use `$using-agents`
and pass `model: aperture/gpt-6-luna` and `thinking: medium` to `agent`. If the
requested delegation is unavailable, report the specific blocker and obtain
authorization before changing the model, effort, or execution approach.

If tasks are too big for a luna agent break them down using GPT 6.2 Sol at medium reasoning.
If luna agents continually fail for a specific task escalate to a sol agent.

## Deliver and babysit

1. Review the integrated diff and validation results against the acceptance
   criteria. Route gaps back to Luna. Open or update the PR with a brief summary
   of the change and validation results. Link the source issue when applicable.
2. Always use `gh pr-artifact publish` to upload evidence to the PR's
   **Artifacts** tab. If the extension is missing, run
   `gh extension install github/gh-pr-artifact` once.

   Write a Markdown report with the checks run, observed results, and any
   gaps. For visual changes, reference before-and-after screenshots in the
   report and pass `--attach` for each file. Omit both flags for text alone.
   Set `PR_URL` to the PR URL and `VALIDATED_SHA` to the full commit SHA
   covered by the report.

   ```sh
   gh pr-artifact publish "$PR_URL" --name validation \
     --commit "$VALIDATED_SHA" --body-file evidence.md \
     --attach before.png --attach after.png
   ```

   Use the artifact number from the publish output to verify the commit
   and get the link (replace `1` with that number).

   ```sh
   gh pr-artifact view "$PR_URL" 1 --json commitOid,url
   ```

   Link the verified artifact in the PR's Evidence section. Reuse the same
   name to update it after each fix. If the upload fails, report the error
   and include the evidence in the PR body.
3. Load and follow `$babysit-pr` through completion. Run the watch yourself.
   Verify findings against the current head. Delegate fixes and their validation
   to Luna, then push and repeat step 2 for the new head. Resume the watch
   and apply the repository's merge gate to that head.
4. Report the PR URL, validation, and final CI and review status after the latest
   head meets the gate. If delivery is blocked, report the specific blocker and
   the PR URL if one exists. Merge only when explicitly requested.
