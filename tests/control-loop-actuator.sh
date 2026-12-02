#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
runner="$repo/skills/design-control-loop/references/run-actuator.sh"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
mkdir bin
export PATH="$tmp/bin:$PATH" ACTUATOR_SKILL='project skill/SKILL.md' ACTUATOR_MODEL=test-model
unset ACTUATOR
mkdir 'project skill'
: > "$ACTUATOR_SKILL"
printf 'Apply the selected work.\n' > prompt.md

cat > bin/mock <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
case ${0##*/} in
  pi)
    [[ $# == 6 && $1 == -p && $3 == --approve && $4 == --no-session && $5 == --model && $6 == test-model ]]
    input=$2
    ;;
  codex)
    [[ $# == 11 && $1 == -a && $2 == never && $3 == exec && $4 == --sandbox && $5 == workspace-write ]]
    [[ $6 == --ephemeral && $7 == --output-last-message && $9 == --model && ${10} == test-model && ${11} == - ]]
    input=$(cat)
    ;;
  claude)
    [[ $# == 8 && $1 == --print && $2 == --output-format && $3 == text && $4 == --no-session-persistence && $5 == --permission-mode && $6 == acceptEdits && $7 == --model && $8 == test-model ]]
    input=$(cat)
    ;;
esac
[[ $input == *"$ACTUATOR_SKILL"* && $input == *'Apply the selected work.'* && $input == *'Leave edits uncommitted'* ]]
if [[ ${0##*/} == codex ]]; then
  printf 'transcript\n'
  printf 'final markdown\n' > "$8"
else
  printf 'final markdown\n'
fi
MOCK
chmod +x bin/mock
for cli in pi codex claude; do ln -s mock "bin/$cli"; done

bash "$runner" prompt.md 'response file.md'
[[ $(< 'response file.md') == 'final markdown' ]]
ACTUATOR=codex bash "$runner" prompt.md 'response file.md' 2> diagnostics.log
[[ $(< 'response file.md') == 'final markdown' && $(< diagnostics.log) == transcript ]]
ACTUATOR=claude bash "$runner" prompt.md 'response file.md'
[[ $(< 'response file.md') == 'final markdown' ]]
if ACTUATOR=unknown bash "$runner" prompt.md 'response file.md' 2> diagnostics.log; then exit 1; fi
[[ ! -e 'response file.md' && $(< diagnostics.log) == 'Unknown actuator:'* ]]
printf 'PASS actuator runner: Pi default, Codex, Claude Code, and invalid selection\n'
