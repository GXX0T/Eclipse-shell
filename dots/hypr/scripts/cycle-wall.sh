#!/usr/bin/env bash

WALL_DIR="$HOME/Pictures/wallpapers"
STATE_FILE="$HOME/.cache/current_wallpaper"

# Gather sorted list of images (supports jpg, jpeg, png, webp)
mapfile -t WALLS < <(find "$WALL_DIR" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | sort -V)

COUNT=${#WALLS[@]}
[ "$COUNT" -eq 0 ] && exit 1

# Find current index from state file (or fallback to hyprpaper listactive)
CURRENT=$(cat "$STATE_FILE" 2>/dev/null)
[ -z "$CURRENT" ] && CURRENT=$(hyprctl hyprpaper listactive | head -n1 | awk '{print $2}')

INDEX=0
for i in "${!WALLS[@]}"; do
    if [[ "${WALLS[$i]}" == "$CURRENT" ]]; then
        INDEX=$i
        break
    fi
done

# Step forward (+1) or backward (-1) with wrap-around
if [[ "$1" == "next" ]]; then
    NEXT_INDEX=$(( (INDEX + 1) % COUNT ))
else
    NEXT_INDEX=$(( (INDEX - 1 + COUNT) % COUNT ))
fi

NEXT_WALL="${WALLS[$NEXT_INDEX]}"
echo "$NEXT_WALL" > "$STATE_FILE"

# Apply to both monitors
hyprctl hyprpaper wallpaper "HDMI-A-1,$NEXT_WALL,cover"
hyprctl hyprpaper wallpaper "HDMI-A-2,$NEXT_WALL,cover"

# Regenerate Material 3 colors with matugen
matugen image "$NEXT_WALL" --source-color-index 0
