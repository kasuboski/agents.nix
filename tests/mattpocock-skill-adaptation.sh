#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source="$root/skills/mattpocock"
adapter="$root/scripts/adapt-mattpocock-skills.sh"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

has() { grep -Fq -- "$2" "$1"; }

for agent in pi codex; do
  copy="$tmp/$agent"
  cp -R -- "$source" "$copy"
  chmod -R u+w "$copy"
  bash "$adapter" "$agent" "$copy"
  case "$agent" in pi) prefix='/skill:' ;; codex) prefix='$' ;; esac

  has "$copy/engineering/ask-matt/SKILL.md" "\`${prefix}grill-with-docs\`"
  has "$copy/productivity/grill-me/SKILL.md" "Invoke \`${prefix}grilling\`."
  has "$copy/engineering/wayfinder/SKILL.md" "invoke \`${prefix}grilling\` and \`${prefix}domain-modeling\`"
  has "$copy/engineering/prototype/UI.md" '/prototype/<name>'
  has "$copy/engineering/setup-matt-pocock-skills/SKILL.md" 'docs/agents/triage-labels.md'
  cmp "$source/engineering/ask-matt/agents/openai.yaml" "$copy/engineering/ask-matt/agents/openai.yaml"
  has "$copy/engineering/ask-matt/agents/openai.yaml" 'allow_implicit_invocation: false'
  has "$copy/engineering/ask-matt/SKILL.md" 'disable-model-invocation: true'
done

has "$source/engineering/ask-matt/SKILL.md" "\`/grill-with-docs\`"
has "$source/productivity/grill-me/SKILL.md" 'Call the Skill tool with "grilling".'
printf 'PASS canonical skill source, Pi and Codex invocations, and upstream metadata\n'
