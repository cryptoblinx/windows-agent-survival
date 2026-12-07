#!/bin/sh
# Copy every skill in skills/ into a Claude Code skills folder.
# Usage: bin/install.sh            -> ~/.claude/skills (all projects)
#        bin/install.sh <project>  -> <project>/.claude/skills (one project)
set -eu

repo_dir=$(cd "$(dirname "$0")/.." && pwd)

if [ $# -gt 0 ]; then
  target="$1/.claude/skills"
else
  target="$HOME/.claude/skills"
fi

mkdir -p "$target"
for skill in "$repo_dir"/skills/*/; do
  name=$(basename "$skill")
  mkdir -p "$target/$name"
  cp "$skill"SKILL.md "$target/$name/SKILL.md"
  echo "installed $name"
done
echo "Done: $target. Restart Claude Code to load them."
