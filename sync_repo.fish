#!/usr/bin/env fish
set REPO_DIR ~/projects/eclipse-shell
rsync -av --delete --exclude="eclipse_installer/" --exclude="*.json" --exclude="*.md" --exclude="*.log" --exclude="cache/" --exclude=".git/" ~/.config/quickshell/ "$REPO_DIR/quickshell/"
rsync -av --delete --exclude="*.bak" --exclude="*.save*" ~/.config/hypr/ "$REPO_DIR/dots/hypr/"
rsync -av --delete ~/.config/kitty/ "$REPO_DIR/dots/kitty/"
rsync -av --delete --exclude="fish_variables" ~/.config/fish/ "$REPO_DIR/dots/fish/"
rsync -av --delete ~/.config/matugen/ "$REPO_DIR/dots/matugen/"
rsync -av --delete ~/.config/fastfetch/ "$REPO_DIR/dots/fastfetch/"
mkdir -p "$REPO_DIR/dots/starship"
cp ~/.config/starship.toml "$REPO_DIR/dots/starship/starship.toml" 2>/dev/null; true
cd "$REPO_DIR"
git status -s
