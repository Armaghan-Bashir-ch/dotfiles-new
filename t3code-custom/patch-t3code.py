#!/usr/bin/env python3
"""In-place, same-length patcher for T3 Code Nightly app.asar.

Applies three UI patches while preserving ASAR byte offsets:
1. DOM glass context menu instead of Electron's native GTK menu.
2. Nightly starry-sky sidebar artwork enabled on custom themes (without pill fallback).
3. Thread Details popover stays open on focus-out / outside-press.

Usage:
    sudo python3 patch-t3code.py           # apply patches (backs up .bak once)
    python3 patch-t3code.py --check        # verify patch state without modifying
    sudo python3 patch-t3code.py --restore # restore app.asar from app.asar.bak
"""

from __future__ import annotations

import argparse
import pathlib
import re
import shutil
import sys

DEFAULT_ASAR = pathlib.Path("/opt/t3code-nightly-bin/resources/app.asar")


def pad_same_length(old: bytes, new: bytes, name: str) -> bytes:
    if len(new) > len(old):
        raise ValueError(f"{name}: replacement ({len(new)}B) exceeds target ({len(old)}B)")
    return new + b" " * (len(old) - len(new))


def build_patches():
    return [
        (
            "dom-context-menu",
            re.compile(
                rb"contextMenu:\{show:async\((\w+),(\w+),(\w+)\)=>window\.desktopBridge\?"
                rb"window\.desktopBridge\.showContextMenu\(\1,\2,\3\):(\w+)\(\1,\2,\3\),"
                rb"close:async\(\)=>\{window\.desktopBridge\|\|(\w+)\(\)\}\}"
            ),
            lambda m: (
                b"contextMenu:{show:async("
                + m.group(1) + b"," + m.group(2) + b"," + m.group(3)
                + b")=>" + m.group(4) + b"("
                + m.group(1) + b"," + m.group(2) + b"," + m.group(3)
                + b"),close:async()=>{" + m.group(5) + b"()}}"
            ),
            re.compile(rb"contextMenu:\{show:async\(\w+,\w+,\w+\)=>\w+\(\w+,\w+,\w+\),close:async\(\)=>\{\w+\(\)\}\} {10,}"),
        ),
        (
            "nightly-artwork-allow",
            re.compile(
                rb"function (\w+)\((\w+)\)\{let (\w+)=\w+\(\2\);return \w+\.find\(\w+=>\w+\.id===\3\)\?\.sidebarArtwork===!0\}"
            ),
            lambda m: b"function " + m.group(1) + b"(){return!0}",
            re.compile(rb"function \w+\(\)\{return!0\} {10,}"),
        ),
        (
            "nightly-artwork-no-pill-fallback",
            re.compile(
                rb"return (\w+)\.paletteThemeActive&&!\1\.paletteThemeAllowsArtwork&&(\w+)\?`pill`:\1\.mode\}"
            ),
            lambda m: b"return " + m.group(1) + b".mode}",
            re.compile(rb"mode!==`pill`&&(\w+)\.mode!==`none`;return \1\.mode {10,}\}"),
        ),
        (
            "thread-details-stay-open",
            re.compile(
                rb"let (\w+)=(\w+)\.reason===`focus-out`\?\2\.event\.relatedTarget:\2\.reason===`outside-press`\?\2\.event\.target:null;"
                rb"!(\w+)&&\1 instanceof Element&&\1\.closest\(`\[data-thread-find-bar\]`\)\?\2\.cancel\(\):"
                rb"(\w+\.getState\(\)\.setThreadPanelOpen\(\w+,`popover`,\3\))\}"
            ),
            lambda m: (
                b"!" + m.group(3) + b"&&(" + m.group(2)
                + b".reason===`focus-out`||" + m.group(2)
                + b".reason===`outside-press`)?" + m.group(2)
                + b".cancel():" + m.group(4) + b"}"
            ),
            re.compile(
                rb"!\w+&&\(\w+\.reason===`focus-out`\|\|\w+\.reason===`outside-press`\)\?\w+\.cancel\(\):"
                rb"\w+\.getState\(\)\.setThreadPanelOpen\(\w+,`popover`,\w+\) {10,}\}"
            ),
        ),
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description="Patch T3 Code app.asar in place.")
    parser.add_argument("--asar", type=pathlib.Path, default=DEFAULT_ASAR)
    parser.add_argument("--check", action="store_true", help="Check patch status without writing.")
    parser.add_argument("--restore", action="store_true", help="Restore app.asar from .bak.")
    args = parser.parse_args()

    asar = args.asar
    bak = asar.with_suffix(".asar.bak")

    if args.restore:
        if not bak.exists():
            print(f"Backup not found: {bak}", file=sys.stderr)
            return 1
        shutil.copy2(bak, asar)
        print(f"Restored {asar} from {bak}")
        return 0

    if not asar.exists():
        print(f"ASAR not found: {asar}", file=sys.stderr)
        return 1

    data = bytearray(asar.read_bytes())
    patches = build_patches()
    changed = 0
    failed = 0

    for name, pattern, repl_fn, applied_pattern in patches:
        match = pattern.search(data)
        if match:
            if args.check:
                print(f"[unpatched] {name}")
            else:
                old = match.group(0)
                new = pad_same_length(old, repl_fn(match), name)
                # Keep closing brace at end if original ended with '}'
                if old.endswith(b"}") and new.rstrip(b" ").endswith(b"}"):
                    inner = new.rstrip(b" ")[:-1]
                    new = inner + b" " * (len(old) - len(inner) - 1) + b"}"
                data[match.start():match.end()] = new
                print(f"[patched]   {name}")
                changed += 1
        elif applied_pattern.search(data):
            print(f"[applied]   {name}")
        else:
            print(f"[not found] {name} (T3 Code bundle may have changed)", file=sys.stderr)
            failed += 1

    if args.check:
        return 1 if failed else 0

    if changed > 0:
        if not bak.exists():
            shutil.copy2(asar, bak)
            print(f"Created backup: {bak}")
        tmp = asar.with_suffix(".asar.tmp")
        tmp.write_bytes(data)
        tmp.replace(asar)
        print(f"Wrote {changed} patch(es) to {asar} (restart T3 Code to apply)")
    else:
        print("No changes needed.")

    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
