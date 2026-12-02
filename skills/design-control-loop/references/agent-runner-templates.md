# Actuator runner

Ask the user to select **Pi (default)**, **Codex**, or **Claude Code**. Use the same CLI, model, and permission policy for local testing, scheduled/manual runs, and `/iterate`. The agent helping design the loop need not be the actuator.

Copy [`run-actuator.sh`](run-actuator.sh) into the target repo (for example, `.github/scripts/`). Run it from the repository root with a prompt file and a separate response path:

```bash
ACTUATOR=pi \
ACTUATOR_SKILL=.pi/skills/my-task/SKILL.md \
bash .github/scripts/run-actuator.sh /tmp/agent-prompt.md /tmp/pr-body.md
```

Set `ACTUATOR=codex` or `ACTUATOR=claude` and point `ACTUATOR_SKILL` at the corresponding file to choose another CLI. `ACTUATOR_MODEL` is optional if the CLI has a usable default. Test in a disposable branch or worktree before wiring CI. The runner tells the actuator to read the skill and leave edits uncommitted. On success the response file contains the final message, not a transcript; stderr is for diagnostics. Validate scope and tests independently before giving the workflow permission to publish.

| Actuator | CI install package | Credentials and permissions |
| --- | --- | --- |
| Pi | `@earendil-works/pi-coding-agent` | Use the configured provider's credential environment variable. If needed, pass the provider and model together as `ACTUATOR_MODEL=provider/model`. The runner uses `--approve` to load trusted project resources and `--no-session` to avoid retaining transcripts. |
| Codex | `@openai/codex` | Use `OPENAI_API_KEY` for the OpenAI provider or the configured provider's supported credential. The runner uses non-interactive workspace-write mode and captures only `--output-last-message`. Keep Git metadata writes and network-dependent validation outside the actuator. |
| Claude Code | `@anthropic-ai/claude-code` | Use `ANTHROPIC_API_KEY` for the default backend or the configured backend's supported credential. The runner uses print mode and `acceptEdits`; edit the runner's `--allowedTools` rules only to permit the exact shell commands the loop requires, or run those commands in the separate validation step. |

## CI configuration

- Set `ACTUATOR` and `ACTUATOR_SKILL` in the generated workflow, and set the repository variable `ACTUATOR_VERSION` to the locally tested version of that CLI. Set `ACTUATOR_MODEL` in repository variables if needed. Prefer the repo's existing pinned launcher if it already supplies equivalent headless behavior.
- Adapt the credential environment in the run step to expose only the chosen provider's secrets. Use environment variables or the repo's established credential mechanism, not command arguments, prompt text, or the memory file. Keep GitHub write credentials in the publishing steps, not the actuator step.
- Run the scheduled/manual prompt and `/iterate` prompt through the same runner. Keep diagnostics separate from the final Markdown, and do not publish diagnostics if they contain sensitive inputs or results.
