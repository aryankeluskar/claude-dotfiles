#!/usr/bin/env bash
# Capture the live Claude config into this repo, commit, and push.
# Run this on whichever machine you just edited config on.
# Skills: only directories already in agents/skills/ — never the rest of
# ~/.agents/skills (that tree can hold hundreds of unrelated live skills).
set -eo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cp "$HOME/.claude/settings.json"            "$REPO/claude/settings.json"
cp "$HOME/.claude/hooks/assume_yes_stop.py" "$REPO/claude/hooks/assume_yes_stop.py"
cp "$HOME/.claude/statusline.py"            "$REPO/claude/statusline.py"

# Round-trip only curated skills. Extra live skills stay on the machine.
# Exclude nested git metadata and common secret filenames so a live skill
# that happens to be a clone (or contain auth files) cannot land here.
RSYNC_EXCLUDES=(
  --exclude='.git/'
  --exclude='.credentials.json'
  --exclude='.env'
  --exclude='.env.*'
  --exclude='auth.json'
)
for d in "$REPO"/agents/skills/*/; do
  [ -d "$d" ] || continue
  name="$(basename "$d")"
  src="$HOME/.agents/skills/$name"
  if [ -d "$src" ]; then
    rsync -a "${RSYNC_EXCLUDES[@]}" "$src/" "$REPO/agents/skills/$name/"
  fi
done

cd "$REPO"
git add -A
git diff --cached --quiet && { echo "nothing changed"; exit 0; }
git commit -q -m "sync from $(hostname -s 2>/dev/null || hostname) $(date '+%Y-%m-%d %H:%M')"
if git remote | grep -q .; then
  git push -q && echo "pushed"
else
  echo "committed locally. Set a remote then push, e.g.:"
  echo "  git -C $REPO remote add origin git@github.com:<you>/dotfiles-claude.git"
  echo "  git -C $REPO push -u origin main"
fi
