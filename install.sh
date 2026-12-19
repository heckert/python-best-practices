#!/usr/bin/env bash
# Install these skills as personal Claude Code skills.
#
# Copies every directory under skills/ to ~/.claude/skills/. A skill that
# would be overwritten is moved to a timestamped backup first. Skills that
# already match are left alone, so running the script again changes nothing
# and creates no backups. Nothing else under ~/.claude is touched.
#
# Set CLAUDE_HOME to install somewhere other than ~/.claude.

set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
claude_home="${CLAUDE_HOME:-$HOME/.claude}"
skills_dir="$claude_home/skills"
# Skill backups go next to skills/, not inside it: a directory inside skills/
# that contains a SKILL.md would be loaded as a second copy of the skill.
skills_backup_dir="$claude_home/skills-backup"
stamp="$(date +%Y%m%d-%H%M%S)"

mkdir -p "$skills_dir"

for source in "$repo_dir"/skills/*/; do
    source="${source%/}"
    name="$(basename "$source")"
    target="$skills_dir/$name"

    if [ -e "$target" ] || [ -L "$target" ]; then
        if [ -d "$target" ] && diff -rq "$source" "$target" >/dev/null 2>&1; then
            echo "unchanged  $target"
            continue
        fi
        backup="$skills_backup_dir/$name.$stamp"
        mkdir -p "$skills_backup_dir"
        mv "$target" "$backup"
        echo "backed up  $target -> $backup"
    fi

    cp -R "$source" "$target"
    echo "installed  $target"
done
