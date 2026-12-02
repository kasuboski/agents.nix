#!/usr/bin/env bash
set -euo pipefail

# Edit a writable copy of the upstream collection, never the vendored source.
if [[ $# != 2 || ! -d $2 ]]; then
  echo "Usage: $0 pi|codex <copied-collection>" >&2
  exit 2
fi
case $1 in
  pi) prefix='/skill:' ;;
  codex) prefix='$' ;;
  *) echo "Unknown agent: $1" >&2; exit 2 ;;
esac
root=$2
names=()
for manifest in "$root"/*/*/SKILL.md; do
  [[ -f $manifest ]] || continue
  dir=${manifest%/*}
  names+=("${dir##*/}")
done
if ((${#names[@]} == 0)); then
  echo "No skill manifests under $root" >&2
  exit 2
fi

scratch=$(mktemp)
trap 'rm -f -- "$scratch"' EXIT
while IFS= read -r -d '' doc; do
  LC_ALL=C awk -v names="${names[*]}" -v prefix="$prefix" '
    BEGIN {
      count = split(names, list, " ")
      for (i = 1; i <= count; i++) skill[list[i]] = 1
    }

    # Match standalone commands, not filenames, links, routes, or branches.
    function slash_commands(line,    pos, tail, start, len, name, before, after, out) {
      pos = 1
      while (match(substr(line, pos), /\/[a-z][a-z0-9-]*/)) {
        start = pos + RSTART - 1
        len = RLENGTH
        name = substr(line, start + 1, len - 1)
        before = start == 1 ? "" : substr(line, start - 1, 1)
        tail = substr(line, start + len)
        after = substr(tail, 1, 1)
        out = out substr(line, pos, start - pos)
        if ((name in skill) && before !~ /[[:alnum:]_.\/:-]/ && after !~ /[[:alnum:]_\/-]/ && tail !~ /^\.[[:alnum:]_]/)
          out = out prefix name
        else
          out = out "/" name
        pos = start + len
      }
      return out substr(line, pos)
    }

    function skill_calls(line,    pos, start, len, text, part, link, verb, out) {
      pos = 1
      while (match(substr(line, pos), /[Cc]all the Skill tool twice, for "[a-z0-9-]+" and "[a-z0-9-]+"|[Cc]all(s|ing)? the Skill tool with ["`][a-z0-9-]+["`]/)) {
        start = pos + RSTART - 1
        len = RLENGTH
        text = substr(line, start, len)
        split(text, part, /["`]/)
        out = out substr(line, pos, start - pos)
        if ((part[2] in skill) && (part[4] == "" || (part[4] in skill))) {
          verb = text ~ /^[A-Z]/ ? "Invoke" : "invoke"
          if (text ~ /^calls /) verb = "invokes"
          if (text ~ /^calling /) verb = "invoking"
          link = "`" prefix part[2] "`"
          if (part[4] != "") link = link " and `" prefix part[4] "`"
          out = out verb " " link
        } else {
          out = out text
        }
        pos = start + len
      }
      return out substr(line, pos)
    }

    {
      line = skill_calls(slash_commands($0))
      gsub(/call the Skill tool for/, "load", line)
      print line
    }
  ' "$doc" > "$scratch"
  if ! cmp -s -- "$scratch" "$doc"; then
    cat -- "$scratch" > "$doc"
  fi
done < <(find "$root" -type f -name '*.md' -print0)
