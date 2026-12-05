# Repository instructions

These instructions apply to `/home/armaghan/dotfiles` and its descendants unless a deeper `AGENTS.md` or `AGENTS.override.md` narrows them.

Codex loads instruction files from the global scope, then from the repository root toward the working directory. More specific instructions override broader ones. Keep this file repository-wide and durable; put component-specific rules in a nested file. Do not duplicate model-system instructions here.

## Repository purpose

This is an Arch Linux dotfiles repository for a Hyprland desktop. The repository is public and is linked into the user's configuration directories, so changes here can affect the live desktop.

The repository is the source of truth for managed configuration. Before editing a path under `~/.config`, check whether it resolves to this repository. Prefer editing the repository source, not a generated or copied target.

## Scope and authority

- Work only on the files and systems named by the current request.
- Do not change files outside this repository unless the user explicitly names the external target and the change is necessary for that request. Examples include a T3 Code theme or a Zen Browser profile file.
- Preserve unrelated user changes. Never reset, discard, overwrite, or clean unrelated work.
- Do not commit, amend, push, tag, create a branch, open a pull request, or change remote state unless the user explicitly requests that exact action.
- Do not install packages or dependencies. Provide the command for the user to run instead.
- Never use `sudo`. If elevated access is required, stop and explain the blocker.
- Never expose credentials, tokens, cookies, private keys, or secret file contents in output.

## Safety boundaries

- Do not run destructive commands such as `git reset --hard`, `git checkout --`, broad recursive deletion, or unscoped file replacement.
- Before deleting or replacing a material file, resolve the exact path and confirm that it is within the requested scope. Prefer a recoverable move or a precise edit when practical.
- Do not launch, reload, signal, or kill an existing desktop application or service unless the user explicitly asks for that runtime action or it is unavoidable and clearly authorized by the task.
- Do not leave diagnostic processes, preview instances, child processes, temporary daemons, or external tools running after a test.
- Treat `/tmp` projects and cloned external repositories as separate state. Do not modify them during dotfiles work unless the user explicitly includes them.

## Before editing

For a non-trivial change, state a short plan and acceptance checks before making edits. Trace the real path the user will use:

1. Identify the entry point: keybind, module, script, config, service, or command.
2. Identify the files and downstream components that consume the change.
3. Identify whether the target is source, generated output, a symlink, or runtime state.
4. Identify the smallest safe verification that proves the requested behavior.

For a small, obvious edit, keep the plan brief. Do not force broad repository discovery for a local change.

Check the relevant worktree state before editing. A dirty worktree is normal; preserve changes that are not part of the request.

## Editing rules

- Use `apply_patch` for normal text-file edits.
- Do not use `cat`, shell redirection, or ad-hoc scripts to overwrite text files.
- Use the repository's formatter, validator, or generator when one exists.
- Keep changes small and local. Do not rewrite neighboring configuration for style alone.
- Match existing names, indentation, paths, color tokens, UI patterns, and script conventions.
- Add direct, useful comments only. Do not add comments that describe obvious code or mention the agent.
- Use `rg` and `rg --files` for search. Avoid `fd`, `zoxide`, and broad recursive searches through binary, database, minified, or generated directories.
- Use the default shell for short commands. Do not execute Bash scripts without explicit authorization. New Bash scripts, when genuinely required by the repository, must use `#!/usr/bin/env bash`.
- Do not use `gh`, `stow`, `nitch`, `notify-send`, or `hyprctl` unless the user explicitly authorizes that tool for the current task. Use read-only alternatives where possible.

## Dotfiles conventions

- Hyprland configuration lives under `hypr/`; shell helpers live under `hypr/scripts/`.
- Waybar configuration lives under `waybar/`. Inspect the existing module grouping and style before changing it.
- Do not add a new Waybar module to a module list unless the user asks for it. When the user asks to wire one in, follow the existing middle-module convention.
- Quickshell modules must match the existing glass, transparent, blurred visual language and must not create unnecessary polling, subprocesses, or background CPU use.
- For QML changes, validate with `qmllint` when available. Do not claim runtime success without running the requested, authorized runtime check.
- For shell scripts, inspect quoting, exit behavior, process lifetime, and cleanup. Never leave a watcher or child process running after a diagnostic test.
- For CSS/UI changes, inspect sibling components and verify the affected state, including hover, active, empty, and error states when relevant.

## Verification

Verification must match the risk and the user's request:

- JSON/JSONC: validate syntax with an available parser or the application's validation command.
- CSS: check selectors and affected source paths; use the application's own validation or a user-provided screenshot when available.
- Shell: use safe syntax checks and focused dry runs where possible; do not run scripts that mutate the system unless authorized.
- QML: run `qmllint` and inspect the actual import path; runtime testing requires explicit authorization to start or reload the shell.
- External configuration: verify the exact target file and stored value after the edit. Distinguish local file changes from live client/server state.
- Never treat code existence as proof that a feature is wired, deployed, or live.

Before declaring completion, report:

- what changed;
- the exact files or external paths changed;
- what validation passed;
- whether the change is live or still requires a reload/restart by the user;
- any remaining blocker or untested path.

Use precise language: `implemented`, `validated`, `live-verified`, or `blocked`. Do not say “fixed” when only the source was edited and runtime behavior was not checked.

## Git and handoff

- Do not commit by default.
- If the user explicitly requests a commit or push, first inspect the scoped status and run `git diff .` before the operation, then summarize the exact files included. Do not include unrelated changes.
- Do not push public dotfiles changes without the user's explicit approval.
- End implementation tasks with a short handoff and clickable absolute file links when files are relevant.

## Instruction maintenance

This file should describe durable repository behavior, not temporary debugging history or one model's quirks. Revisit it after major tooling changes or when an instruction repeatedly causes wasted work. Remove rules that no longer change decisions. Keep the root file focused; add a nested file only when a subtree truly needs different rules.
