# Model-invoked vs user-invoked

Every `SKILL.md` in this repo is a skill. The one axis that splits them is **invocation** — who can reach it:

- **User-invoked** — reachable **only by the human typing its name**. Set `disable-model-invocation: true` in the frontmatter. The `description` is **human-facing**: a one-line summary read by a person browsing slash-commands. Strip trigger lists ("Use when the user says…").
- **Model-invoked** — reachable by **model or user**. The default: omit `disable-model-invocation`. The `description` is **model-facing** and keeps rich trigger phrasing ("Use when the user wants…, mentions…, asks for…") so auto-invocation fires. The test for whether a skill should stay model-invoked: _could the model usefully reach for this autonomously?_ (Reuse is the reason to extract a skill, not the test.)

User-invoked skills are hidden from automatic invocation. Claude Code and Pi honor `disable-model-invocation`; Codex uses `policy.allow_implicit_invocation: false` in `agents/openai.yaml`. The human-facing command is `/name` in Claude Code, `$name` in Codex, and `/skill:name` in Pi.

Bucket `README.md`s and the top-level `README.md` group entries into **User-invoked** and **Model-invoked**.

## Dependencies between them

Keep the upstream skill references (for example, `/grill-with-docs` or a named `Skill` tool call) in source. Packaging adapts them for Pi and Codex. Shared reference docs live inside the skill that owns them; other skills reach that material by invoking the skill rather than linking across folders.

## Passive vs active domain work

Merely _reading_ `GLOSSARY.md` for vocabulary is a one-line prose pointer, not the `domain-modeling` skill. Only the active build/sharpen discipline (challenge terms, edge-case scenarios, write ADRs, update `GLOSSARY.md` inline) is `domain-modeling`.
