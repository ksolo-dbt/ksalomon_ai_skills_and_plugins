#!/usr/bin/env bash
# Builds upload files in dist/ for tools that take a file instead of a repo:
#   dist/<skill>.zip       one skill, for ChatGPT, Claude (skill upload), Gemini or Antigravity
#   dist/<project>.plugin  a whole project, for claude.ai plugin upload
# Usage: scripts/package.sh            (every project)
#        scripts/package.sh <project>  (one project)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$root/dist"
projects=("$@")
if [ ${#projects[@]} -eq 0 ]; then
  for d in "$root"/*/skills; do projects+=("$(basename "$(dirname "$d")")"); done
fi
for project in "${projects[@]}"; do
  dir="$root/$project"
  [ -d "$dir/skills" ] || { echo "No skills/ folder in $project" >&2; exit 1; }
  for skill in "$dir"/skills/*/; do
    name="$(basename "$skill")"
    rm -f "$root/dist/$name.zip"
    (cd "$dir/skills" && zip -qr "$root/dist/$name.zip" "$name" -x '*.DS_Store')
    echo "dist/$name.zip"
  done
  rm -f "$root/dist/$project.plugin"
  (cd "$dir" && zip -qr "$root/dist/$project.plugin" . -x '*.DS_Store')
  echo "dist/$project.plugin"
done
