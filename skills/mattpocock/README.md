# Matt Pocock's Skills

Vendored from [mattpocock/skills](https://github.com/mattpocock/skills) at [`6fd947921b935b7e1e69293a200400f0fdd5c15f`](https://github.com/mattpocock/skills/commit/6fd947921b935b7e1e69293a200400f0fdd5c15f). We include the `engineering`, `productivity`, and `in-progress` buckets, including their `agents/openai.yaml` metadata. The `personal` bucket is also in scope if upstream adds it. We don't vendor upstream plugin registration, hooks, or other buckets.

Claude Code loads the upstream text unchanged. Codex keeps the upstream metadata and gets `$name` references in place of Claude-style skill calls. Pi gets `/skill:name` references in its built copy. The [packaging adapter](../../scripts/adapt-mattpocock-skills.sh) runs at build time, including when developing with `nix run .#pi-ext`. Pi and Claude Code honor `disable-model-invocation` in `SKILL.md`; Codex uses the upstream `agents/openai.yaml` policy.

See the bucket READMEs for the skill lists and [`docs/invocation.md`](docs/invocation.md) for invocation guidance.

## Syncing upstream

1. Check out the desired upstream revision and record its full commit hash above.
2. Mirror the selected buckets byte-for-byte, including `agents/` metadata and upstream additions, renames, and deletions. Do not apply Pi-specific edits to the vendored files.
3. If a new upstream invocation form needs support, update the packaging adapter and its tests. Do not rewrite routes, paths, or unrelated slash commands.
4. Compare the vendored buckets against the pinned checkout. Run `bash tests/mattpocock-skill-adaptation.sh`, then build `.#pi-ext`, `.#claude-code`, and `.#codex`.
