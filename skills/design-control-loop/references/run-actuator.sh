#!/usr/bin/env bash
set -euo pipefail

# Copy into the target repo and tailor the permissions and validation to the loop.
# Run from the repository root: bash <runner> <prompt-file> <response-file>
if [[ $# != 2 ]]; then
  echo "Usage: $0 <prompt-file> <response-file>" >&2
  exit 2
fi
prompt=$1
response=$2
: "${ACTUATOR_SKILL:?Set ACTUATOR_SKILL to the repo-local SKILL.md path}"
[[ -f "$ACTUATOR_SKILL" ]] || { echo "Missing actuator skill: $ACTUATOR_SKILL" >&2; exit 2; }
[[ -f "$prompt" ]] || { echo "Missing prompt: $prompt" >&2; exit 2; }
[[ "$prompt" != "$response" && "$ACTUATOR_SKILL" != "$response" ]] || exit 2

input=$(mktemp)
trap 'rm -f -- "$input"' EXIT
{
  printf 'Read and follow the project skill at %s before editing. Leave edits uncommitted; the caller handles Git and publishing.\n\n' "$ACTUATOR_SKILL"
  cat -- "$prompt"
} > "$input"
rm -f -- "$response"

case ${ACTUATOR:-pi} in
  pi)
    args=(--approve --no-session)
    if [[ -n ${ACTUATOR_MODEL:-} ]]; then args+=(--model "$ACTUATOR_MODEL"); fi
    pi -p "$(<"$input")" "${args[@]}" > "$response"
    ;;
  codex)
    args=(--sandbox workspace-write --ephemeral --output-last-message "$response")
    if [[ -n ${ACTUATOR_MODEL:-} ]]; then args+=(--model "$ACTUATOR_MODEL"); fi
    codex -a never exec "${args[@]}" - < "$input" >&2
    ;;
  claude)
    args=(--print --output-format text --no-session-persistence --permission-mode acceptEdits)
    if [[ -n ${ACTUATOR_MODEL:-} ]]; then args+=(--model "$ACTUATOR_MODEL"); fi
    # Add only agreed validation commands, e.g. args+=(--allowedTools 'Bash(npm test)').
    claude "${args[@]}" < "$input" > "$response"
    ;;
  *)
    echo "Unknown actuator: $ACTUATOR (choose pi, codex, or claude)" >&2
    exit 2
    ;;
esac

if [[ ! -s "$response" ]]; then
  echo "Actuator produced no final response" >&2
  exit 1
fi
