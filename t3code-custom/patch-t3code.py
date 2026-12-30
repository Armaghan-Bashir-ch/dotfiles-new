#!/usr/bin/env python3
"""In-place, same-length patcher for T3 Code Nightly app.asar.

Applies UI patches while preserving ASAR byte offsets:
1. DOM glass context menu instead of Electron's native GTK menu.
2. Nightly starry-sky sidebar artwork enabled on custom themes (without pill fallback).
3. Thread Details popover stays open on focus-out / outside-press.
4. Dynamic sidebar auto-fit width (injected from sidebar-autofit.js into index.html).

Usage:
    sudo python3 patch-t3code.py           # apply patches (backs up .bak once)
    python3 patch-t3code.py --check        # verify patch state without modifying
    sudo python3 patch-t3code.py --restore # restore app.asar from app.asar.bak
"""

from __future__ import annotations

import argparse
import hashlib
import pathlib
import re
import shutil
import sys

DEFAULT_ASAR = pathlib.Path("/opt/t3code-nightly-bin/resources/app.asar")
AUTOFIT_SCRIPT = pathlib.Path(__file__).with_name("sidebar-autofit.js")
AUTOFIT_MARKER_PREFIX = b"/*t3code-sidebar-autofit:v1:"


def pad_same_length(old: bytes, new: bytes, name: str) -> bytes:
    if len(new) > len(old):
        raise ValueError(f"{name}: replacement ({len(new)}B) exceeds target ({len(old)}B)")
    return new + b" " * (len(old) - len(new))


def minify_js(code: str) -> str:
    """Safe token-preserving JS whitespace and comment minifier."""
    out: list[str] = []
    i, n = 0, len(code)
    prev_tok = ""
    while i < n:
        c = code[i]
        if c in ('"', "'", "`"):
            q = c
            j = i + 1
            while j < n:
                if code[j] == "\\":
                    j += 2
                elif code[j] == q:
                    j += 1
                    break
                else:
                    j += 1
            tok = code[i:j]
            out.append(tok)
            prev_tok = tok
            i = j
        elif c == "/" and i + 1 < n and code[i + 1] == "/":
            j = code.find("\n", i + 2)
            i = n if j == -1 else j
        elif c == "/" and i + 1 < n and code[i + 1] == "*":
            j = code.find("*/", i + 2)
            i = n if j == -1 else j + 2
        elif c.isspace():
            has_nl = False
            while i < n and code[i].isspace():
                if code[i] == "\n":
                    has_nl = True
                i += 1
            if not out or i >= n:
                continue
            nxt = code[i]
            prev_ch = prev_tok[-1] if prev_tok else ""
            is_id = lambda ch: ch.isalnum() or ch in ("_", "$")
            if is_id(prev_ch) and is_id(nxt):
                out.append(" ")
            elif prev_ch == nxt and prev_ch in ("+", "-"):
                out.append(" ")
            elif (
                has_nl
                and prev_ch not in "{};,([:?=+-*/&|!."
                and nxt not in "})];,.?:"
            ):
                out.append("\n")
        else:
            out.append(c)
            prev_tok = c
            i += 1
    return "".join(out)


def apply_sidebar_autofit(data: bytearray, check_only: bool) -> tuple[int, int]:
    """Inject or update sidebar-autofit.js inside index.html's boot <script>."""
    if not AUTOFIT_SCRIPT.exists():
        print(f"[not found] sidebar-autofit ({AUTOFIT_SCRIPT} missing)", file=sys.stderr)
        return 0, 1

    autofit_min = minify_js(AUTOFIT_SCRIPT.read_text(encoding="utf-8")).encode("utf-8")
    digest = hashlib.sha256(autofit_min).hexdigest()[:12].encode("ascii")
    marker = AUTOFIT_MARKER_PREFIX + digest + b"*/"

    boot_re = re.compile(
        rb"<script>[\s\S]*?const LIGHT_BACKGROUND\s*=\s*\"#ffffff\"[\s\S]*?</script>"
    )
    match = boot_re.search(data)
    if not match:
        print("[not found] sidebar-autofit (index.html boot script not found)", file=sys.stderr)
        return 0, 1

    block = match.group(0)
    inner = block[len(b"<script>"):-len(b"</script>")]

    marker_pos = inner.find(AUTOFIT_MARKER_PREFIX)
    if marker_pos != -1:
        if marker in inner:
            print("[applied]   sidebar-autofit")
            return 0, 0
        if check_only:
            print("[outdated]  sidebar-autofit")
            return 0, 0
        boot_min = inner[:marker_pos].rstrip()
        status = "[updated]   sidebar-autofit"
    else:
        if check_only:
            print("[unpatched] sidebar-autofit")
            return 0, 0
        boot_min = minify_js(inner.decode("utf-8")).encode("utf-8")
        status = "[patched]   sidebar-autofit"

    combined = boot_min + b"\n" + marker + b"\n" + autofit_min
    if len(combined) > len(inner):
        raise ValueError(
            f"sidebar-autofit: payload ({len(combined)}B) exceeds boot script ({len(inner)}B)"
        )
    padded = b"<script>" + combined + b" " * (len(inner) - len(combined)) + b"</script>"
    data[match.start():match.end()] = padded
    print(status)
    return 1, 0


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

    af_changed, af_failed = apply_sidebar_autofit(data, args.check)
    changed += af_changed
    failed += af_failed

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
