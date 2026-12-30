#!/usr/bin/env bash
set -euo pipefail

SNAP_DIR="$HOME/.t3/userdata/snap-shots"
OUT_DIR="$HOME/screenshots"
mkdir -p "$SNAP_DIR" "$OUT_DIR"

fifo="$(mktemp -u)"
mkfifo "$fifo"
watch_pid=""
trigger_pid=""

cleanup() {
    if [[ -n "$watch_pid" ]]; then
        pkill -P "$watch_pid" 2>/dev/null || true
        kill "$watch_pid" 2>/dev/null || true
    fi
    [[ -n "$trigger_pid" ]] && kill "$trigger_pid" 2>/dev/null || true
    rm -f "$fifo"
}
trap cleanup EXIT

timeout 5 inotifywait -q -m -e moved_to -e close_write --format '%f' "$SNAP_DIR" >"$fifo" 2>/dev/null &
watch_pid=$!

(
    sleep 0.05
    hyprctl dispatch global com.t3tools.T3Code:capture-window >/dev/null 2>&1 || true
) &
trigger_pid=$!

while IFS= read -r fname; do
    if [[ "$fname" == *.png && "$fname" != *.tmp.png && -f "$SNAP_DIR/$fname" ]]; then
        dest="$OUT_DIR/$(date +%Y-%m-%d-%H%M%S)_t3code-snapshot.png"
        if [[ -e "$dest" ]]; then
            dest="$OUT_DIR/$(date +%Y-%m-%d-%H%M%S-%3N)_t3code-snapshot.png"
        fi
        cp -f -- "$SNAP_DIR/$fname" "$dest" 2>/dev/null || true
        break
    fi
done <"$fifo"
