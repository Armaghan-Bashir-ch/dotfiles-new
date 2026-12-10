#!/usr/bin/env bash
# Shared helper library sourced by runs/* scripts (intentionally non-executable).

DEV_ENV="${DEV_ENV:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DRY_RUN="${DRY_RUN:-0}"

log() {
    if [[ "$DRY_RUN" == "1" ]]; then
        printf '  [DRY_RUN] %s\n' "$1"
    else
        printf '  -> %s\n' "$1"
    fi
}

execute() {
    if [[ "$DRY_RUN" == "1" ]]; then
        printf '  [DRY_RUN] %s\n' "$*"
        return 0
    fi
    "$@"
}

is_installed() {
    pacman -Q "$1" &>/dev/null
}

install_pacman() {
    local to_install=()
    local pkg
    for pkg in "$@"; do
        if ! is_installed "$pkg"; then
            to_install+=("$pkg")
        fi
    done

    if (( ${#to_install[@]} == 0 )); then
        log "pacman: all requested packages already installed"
        return 0
    fi

    log "pacman -S: ${to_install[*]}"
    execute sudo pacman -S --needed --noconfirm "${to_install[@]}"
}

install_yay() {
    local to_install=()
    local pkg
    for pkg in "$@"; do
        if ! is_installed "$pkg"; then
            to_install+=("$pkg")
        fi
    done

    if (( ${#to_install[@]} == 0 )); then
        log "yay: all requested AUR packages already installed"
        return 0
    fi

    if [[ "$DRY_RUN" != "1" ]] && ! command -v yay &>/dev/null; then
        echo "ERROR: yay is not installed. Run ./run 10-aur first." >&2
        return 1
    fi

    log "yay -S: ${to_install[*]}"
    execute yay -S --needed --noconfirm "${to_install[@]}"
}

link_path() {
    local src="$1"
    local dst="$2"

    if [[ ! -e "$src" ]]; then
        echo "WARN: source missing, skipping link: $src" >&2
        return 0
    fi

    if [[ -L "$dst" ]] && [[ "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        log "already linked: $dst -> $src"
        return 0
    fi

    if [[ "$DRY_RUN" == "1" ]]; then
        log "ln -sfn $src $dst"
        return 0
    fi

    mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        local backup="${dst}.bak.$(date +%Y%m%d%H%M%S)"
        log "backing up existing $dst -> $backup"
        mv "$dst" "$backup"
    fi

    ln -sfn "$src" "$dst"
    log "linked $dst -> $src"
}

clone_if_missing() {
    local url="$1"
    local dst="$2"
    shift 2

    if [[ -d "$dst" ]]; then
        log "already present: $dst"
        return 0
    fi

    log "git clone $url -> $dst"
    execute mkdir -p "$(dirname "$dst")"
    execute git clone "$@" "$url" "$dst"
}

enable_service() {
    local unit="$1"
    if systemctl is-enabled "$unit" &>/dev/null; then
        log "service already enabled: $unit"
        return 0
    fi
    log "systemctl enable $unit"
    execute sudo systemctl enable "$unit"
}

enable_user_service() {
    local unit="$1"
    if systemctl --user is-enabled "$unit" &>/dev/null; then
        log "user service already enabled: $unit"
        return 0
    fi
    log "systemctl --user enable $unit"
    execute systemctl --user enable "$unit"
}
