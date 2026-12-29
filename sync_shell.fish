#!/usr/bin/env fish

set -l REPO_DIR (dirname (status --current-filename))

echo "Syncing ~/.config/quickshell -> $REPO_DIR/quickshell (leaving dots/ untouched)..."
mkdir -p "$REPO_DIR/quickshell"
rsync -a --delete \
    --exclude="eclipse_installer" \
    --exclude="__pycache__" \
    --exclude="*.pyc" \
    --include="templates/" \
    --include="templates/colors_template.json" \
    --exclude="*.json" \
    --exclude="*.md" \
    --exclude="*.log" \
    --exclude=".git" \
    ~/.config/quickshell/ "$REPO_DIR/quickshell/"

echo ""
echo "Done! Current git status:"
git -C "$REPO_DIR" status -s
