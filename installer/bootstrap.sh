#!/usr/bin/env bash
set -euo pipefail

# --- Configuration ---
REPO_OWNER="${ECLIPSE_REPO_OWNER:-GXX0T}"
REPO_NAME="${ECLIPSE_REPO_NAME:-Eclipse-shell}"
REPO_BRANCH="${ECLIPSE_REPO_BRANCH:-main}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/eclipse-shell"
LOG_FILE="/tmp/eclipse-bootstrap.log"

export ECLIPSE_DRY_RUN="${ECLIPSE_DRY_RUN:-0}"
for arg in "$@"; do
    case "$arg" in
        --dry-run) export ECLIPSE_DRY_RUN=1 ;;
    esac
done

# --- Terminal Formatting ---
BOLD="\033[1m"
CYAN="\033[36m"
GREEN="\033[32m"
YELLOW="\033[33m"
RED="\033[31m"
RESET="\033[0m"

step() { echo -e "${CYAN}${BOLD}==>${RESET} ${BOLD}$1${RESET}"; }
ok()   { echo -e "${GREEN}  [✓]${RESET} $1"; }
warn() { echo -e "${YELLOW}  [!]${RESET} $1"; }
err()  { echo -e "${RED}  [✗]${RESET} $1" >&2; }

echo -e "${BOLD}Eclipse Shell — Stage 0 Bootstrap${RESET}\n"

# 1. Dependency Check (git, kitty, python, quickshell)
step "Checking required Stage 0 dependencies..."

install_pacman_pkg() {
    local pkg="$1"
    warn "Installing missing package: $pkg"
    sudo pacman -S --needed --noconfirm "$pkg" >>"$LOG_FILE" 2>&1
    ok "Installed $pkg"
}

check_and_install() {
    local bin="$1"
    local pkg="${2:-$1}"
    if command -v "$bin" >/dev/null 2>&1; then
        ok "$bin found"
    else
        install_pacman_pkg "$pkg"
    fi
}

# Refresh sudo upfront if any dependency is missing or for Stage 1
if ! sudo -v; then
    err "Sudo authentication is required to install dependencies."
    exit 1
fi
( while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done ) 2>/dev/null &
SUDO_KEEPALIVE_PID=$!

check_and_install "git" "git"
check_and_install "kitty" "kitty"
check_and_install "python" "python"

# 1b. Ensure an AUR helper (paru or yay) is installed
step "Checking AUR helper (paru / yay)..."
if command -v paru >/dev/null 2>&1; then
    ok "paru found"
elif command -v yay >/dev/null 2>&1; then
    ok "yay found"
else
    warn "No AUR helper found. Building paru-bin..."
    sudo pacman -S --needed --noconfirm base-devel git >>"$LOG_FILE" 2>&1
    PARU_TMP="$(mktemp -d)"
    git clone --depth=1 "https://archlinux.org" "$PARU_TMP/paru-bin" >>"$LOG_FILE" 2>&1
    (
        cd "$PARU_TMP/paru-bin"
        makepkg -si --noconfirm >>"$LOG_FILE" 2>&1
    )
    rm -rf "$PARU_TMP"
    if command -v paru >/dev/null 2>&1; then
        ok "Installed paru-bin"
    else
        err "Failed to build paru-bin. Check $LOG_FILE for details."
        exit 1
    fi
fi

# Quickshell package name on Arch/CachyOS (quickshell or quickshell-git)
if command -v quickshell >/dev/null 2>&1 || command -v qs >/dev/null 2>&1; then
    ok "quickshell found"
else
    if pacman -Si quickshell >/dev/null 2>&1; then
        install_pacman_pkg "quickshell"
    elif command -v paru >/dev/null 2>&1; then
        warn "Installing quickshell-git via paru..."
        paru -S --needed --noconfirm quickshell-git >>"$LOG_FILE" 2>&1
        ok "Installed quickshell-git"
    elif command -v yay >/dev/null 2>&1; then
        warn "Installing quickshell-git via yay..."
        yay -S --needed --noconfirm quickshell-git >>"$LOG_FILE" 2>&1
        ok "Installed quickshell-git"
    else
        err "quickshell is not in official repos and no AUR helper (paru/yay) was found."
        err "Install quickshell manually and re-run this script."
        exit 1
    fi
fi

# 1c. Rebuild quickshell-git if system Qt6 updated past the prebuilt binary's Qt version
if command -v quickshell >/dev/null 2>&1; then
    if quickshell --version 2>&1 | grep -q "without rebuilding the package"; then
        warn "Qt6 version mismatch detected for quickshell — rebuilding quickshell-git..."
        if command -v paru >/dev/null 2>&1; then
            paru -S --needed --noconfirm --rebuild quickshell-git >>"$LOG_FILE" 2>&1 || true
        elif command -v yay >/dev/null 2>&1; then
            yay -S --needed --noconfirm --rebuild quickshell-git >>"$LOG_FILE" 2>&1 || true
        fi
    fi
fi

# 2. Hyprland Session Gate
step "Checking Hyprland session..."

if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    warn "Not currently inside an active Hyprland session."
    if ! command -v Hyprland >/dev/null 2>&1; then
        install_pacman_pkg "hyprland"
    else
        ok "Hyprland binary is already installed."
    fi
    echo ""
    warn "Please log out, select Hyprland in your display manager (or run 'Hyprland' from TTY), and re-run this command."
    exit 0
fi
ok "Active Hyprland session detected ($HYPRLAND_INSTANCE_SIGNATURE)"

# 3. Fetch / Update Repository (Supports Private Token, SSH, or Public HTTPS)
step "Fetching Eclipse Shell repository ($REPO_OWNER/$REPO_NAME)..."

if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    CLONE_URL="https://x-access-token:${GITHUB_TOKEN}@github.com/${REPO_OWNER}/${REPO_NAME}.git"
elif ssh -T git@github.com 2>&1 | grep -q "successfully authenticated"; then
    CLONE_URL="git@github.com:${REPO_OWNER}/${REPO_NAME}.git"
else
    CLONE_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}.git"
fi

if [[ -d "$CACHE_DIR/.git" ]]; then
    git -C "$CACHE_DIR" remote set-url origin "$CLONE_URL"
    git -C "$CACHE_DIR" fetch origin "$REPO_BRANCH" --depth=1 >>"$LOG_FILE" 2>&1
    git -C "$CACHE_DIR" reset --hard "origin/$REPO_BRANCH" >>"$LOG_FILE" 2>&1
    ok "Updated cached repository at $CACHE_DIR"
else
    rm -rf "$CACHE_DIR"
    git clone --depth=1 --branch "$REPO_BRANCH" "$CLONE_URL" "$CACHE_DIR" >>"$LOG_FILE" 2>&1
    ok "Cloned repository to $CACHE_DIR"
fi

# 4. Grant temporary passwordless sudo for detached GUI & launch Stage 1
FIRST_PKG_DIR="$CACHE_DIR/installer/first_package"
if [[ ! -f "$FIRST_PKG_DIR/shell.qml" ]]; then
    err "Stage 1 entrypoint not found at $FIRST_PKG_DIR/shell.qml"
    exit 1
fi

step "Launching Stage 1 Installer Wizard..."
# Modern Hyprland (0.45+) runtime window rules + legacy fallback
hyprctl keyword windowrule "float on, match:title ^(Eclipse Installer)$" >/dev/null 2>&1 || \
    hyprctl keyword windowrulev2 "float, title:^(Eclipse Installer)$" >/dev/null 2>&1 || true
hyprctl keyword windowrule "center on, match:title ^(Eclipse Installer)$" >/dev/null 2>&1 || \
    hyprctl keyword windowrulev2 "center, title:^(Eclipse Installer)$" >/dev/null 2>&1 || true

# Allow detached Stage 1 (pacman & AUR helper) to run without a TTY password prompt
SUDOERS_TMP="/etc/sudoers.d/99-eclipse-installer"
echo "$USER ALL=(ALL:ALL) NOPASSWD: ALL" | sudo tee "$SUDOERS_TMP" >/dev/null
sudo chmod 0440 "$SUDOERS_TMP"

kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true

setsid bash -c '
    export ECLIPSE_REPO_DIR="$1"
    export ECLIPSE_DRY_RUN="$2"
    quickshell -p "$3/shell.qml" >/tmp/eclipse-stage1.log 2>&1
    sudo rm -f /etc/sudoers.d/99-eclipse-installer 2>/dev/null || true
' _ "$CACHE_DIR" "${ECLIPSE_DRY_RUN:-0}" "$FIRST_PKG_DIR" </dev/null >/dev/null 2>&1 &

# Wait briefly until the Eclipse Installer window appears before closing terminal
for _ in {1..30}; do
    if hyprctl clients 2>/dev/null | grep -q "Eclipse Installer"; then
        break
    fi
    sleep 0.2
done

ok "Stage 1 launched! Closing bootstrap terminal..."
sleep 0.4
exit 0
