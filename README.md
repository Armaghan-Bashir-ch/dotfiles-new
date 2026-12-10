# Arch Linux Dotfiles

A complete, modular Arch Linux desktop setup built around **Hyprland (Lua)**, **Waybar**, **6 custom Quickshell glass modules**, **Walker**, **Ghostty**, **Tmux**, **Neovim (NvChad)**, **T3 Code**, **Spicetify + custom Spicy Lyrics**, and **Zen Browser**.

Everything is wired into a Primeagen-style `./run` bootstrap runner so a fresh Arch Linux install can be brought up cleanly, idempotently, and selectively.

---

## Stack Overview

| Layer | Components |
| --- | --- |
| **Window Manager** | Hyprland (`hypr/hyprland.lua`), `hyprlock`, `hypridle`, `hyprpicker`, `hyprsunset`, `hyprshot`, `awww`, `cliphist`, `wlogout` |
| **Bar & Launchers** | Waybar, Walker + Elephant (`glass` theme), Rofi + `rofi-emoji` |
| **Quickshell Glass Suite** | 6 custom QML modules: `bluetooth`, `controlcenter`, `network`, `notify`, `osd`, `powerprofile` (seeded via `~/.cache/wal/colors.json`) |
| **Terminal & Shell** | Ghostty, Alacritty, Zsh + Powerlevel10k + `zsh-autosuggestions` + `fzf-tab` + `pwp`, Atuin, Tmux + TPM |
| **Editor & Dev Tools** | Neovim (NvChad), T3 Code Nightly (`Midnight Pine` theme + custom keybindings + `app.asar` patches), `btop`, `eza`, `lazygit`, `yazi`, `fastfetch` |
| **Theming & Fonts** | JetBrainsMono / CaskaydiaCove / FiraCode / Meslo Nerd Fonts, Papirus icons, Bibata / Catppuccin cursors, GTK / Qt6 / Kvantum |
| **Desktop Apps** | Zen Browser, Spotify + Spicetify + custom Spicy Lyrics fork, Obsidian, Dolphin, Zathura, VLC, Cava |

---

## Fresh Arch Machine Quickstart

Starting from a fresh Arch Linux install with `git` and a sudo-capable non-root user:

```bash
git clone https://github.com/Armaghan-Bashir-ch/dotfiles-new ~/dotfiles
cd ~/dotfiles
./run --dry          # preview every step safely without modifying the system
./run                # install packages, link configs, enable services
```

> Do not run `./run` as `root` — individual scripts call `sudo` only where required.

### Selective Runs

`./run` accepts any substring filter matched against executable script names in `runs/`:

```bash
./run --list            # show all scripts in exact execution order
./run hyprland          # run only 40-hyprland
./run t3code            # run only 80-t3code
./run spicetify         # run only 95-spicetify
./run --dry quickshell  # preview 60-quickshell without making changes
```

---

## Ordered `runs/` Pipeline

`./run` executes every executable script in `runs/` in lexicographical order:

| Order | Script | What It Sets Up |
| --- | --- | --- |
| 1 | `00-base` | Core Arch CLI & dev toolchains; audio, Bluetooth, network, power, and Docker services; tracked CLI config links (`btop`, `eza`, `fastfetch`, `lazygit`, `yazi`) |
| 2 | `10-aur` | `yay` bootstrap, `uv`, and core AUR CLI tools (`wakafetch-git`, `wakatime`, `localsend-bin`) |
| 3 | `20-fonts-themes` | Nerd Fonts, Papirus icons, Bibata / Catppuccin cursors, GTK / Qt6 / Kvantum packages, and `fc-cache` |
| 4 | `30-terminal` | Ghostty, Alacritty, Tmux + TPM, Zsh + Powerlevel10k + `zsh-autosuggestions` + `fzf-tab` + `pwp`, Atuin, and `.zshrc` / `.pk10k.zsh` / `.tmux.conf` |
| 5 | `40-hyprland` | Hyprland (Lua), `hyprlock`, `hypridle`, `hyprpicker`, `hyprsunset`, `hyprshot`, `awww`, `cliphist`, `wlogout`, `~/backgrounds` wallpapers, and `~/.cache/wal/colors.json` seed |
| 6 | `50-bar-launchers` | Waybar, Rofi + `rofi-emoji`, Walker + Elephant, and `waybar` / `rofi` / `walker` config links |
| 7 | `60-quickshell` | Quickshell + all 6 custom glass modules (`bluetooth`, `controlcenter`, `network`, `notify`, `osd`, `powerprofile`) |
| 8 | `70-nvim` | Neovim + NvChad configuration (`nvim/`) |
| 9 | `80-t3code` | `t3code-nightly-bin`, `~/.local/bin/t3code` symlink, `t3code-custom/install.sh` hardlinks (`Midnight Pine`, keybindings, client settings), and `patch-t3code.py` (`app.asar` patches) |
| 10 | `90-apps` | Obsidian, Dolphin, Zathura, VLC, Cava, Zen Browser, Spotify, and Spicetify CLI |
| 11 | `95-spicetify` | Installs `spotify-keybinds.js`, builds the custom Spicy Lyrics fork from `runs/patches/spicy-lyrics.patch` (60 FPS cap, idle CPU fixes, 3x Kawarp speed, spring physics), and applies Spicetify |

---

## T3 Code Custom Setup & Post-Update Restore

`t3code-custom/` tracks the **Midnight Pine** theme, custom keybindings, client UI settings, and an in-place same-length `app.asar` patcher for `t3code-nightly-bin`.

### Initial Install or Re-Patch After a `t3code-nightly` Update

```bash
# 1. Hard-link theme, keybindings, and client UI settings into ~/.t3/userdata/
~/dotfiles/t3code-custom/install.sh

# 2. Apply app.asar patches (DOM glass context menu, Nightly starry-sky artwork, Thread Details stay-open)
sudo python3 ~/dotfiles/t3code-custom/patch-t3code.py
```

### Patcher Maintenance Commands

```bash
# Check patch status without modifying app.asar
python3 ~/dotfiles/t3code-custom/patch-t3code.py --check

# Re-apply patches (creates /opt/t3code-nightly-bin/resources/app.asar.bak once)
sudo python3 ~/dotfiles/t3code-custom/patch-t3code.py

# Revert app.asar cleanly from the saved .bak backup
sudo python3 ~/dotfiles/t3code-custom/patch-t3code.py --restore
```

> Hard links are used by `t3code-custom/install.sh` because T3 Code's theme loader ignores symlinks pointing outside `~/.t3/userdata/themes/`. After restoring on a fresh machine, select **Midnight Pine** in T3 Code theme settings and fully restart T3 Code (`Ctrl+Q` then relaunch) for `app.asar` patches to take effect.

---

## Spicetify & Custom Spicy Lyrics Build

`runs/95-spicetify` installs `spotify-keybinds.js` (`j`/`k`/`l` and arrow-key seeking), clones `Spikerko/spicy-lyrics` at the pinned commit (`runs/patches/spicy-lyrics-base-sha.txt`), applies `runs/patches/spicy-lyrics.patch`, builds with `bun`, and runs `spicetify backup apply`.

### Patched Customizations

- **60 FPS render cap** to prevent runaway frame rates on high-refresh monitors
- **Idle CPU fixes** so background/paused tabs stop burning CPU cycles
- **3x Kawarp animation speed** for snappier background motion
- **Tuned spring physics & progress sync** for lyric line transitions

### Rebuilding After a Spotify Update

Whenever Spotify updates and resets `/opt/spotify/Apps`, re-run:

```bash
./run spicetify
```

> Spotify must be launched and signed in at least once before running Spicetify so `~/.config/spotify/prefs` exists.

---

## Zen Browser Settings, Extensions & Logins Guide

Zen Browser profile data stays **out of this public repo** so credentials, sessions, and browsing history are never exposed. To restore Zen cleanly on a new laptop:

1. **Settings, Extensions, Workspaces, Bookmarks & Pinned Tabs** — Sign into **Mozilla / Zen Account Sync** inside Zen Settings (`Settings → Sync`). Everything syncs end-to-end encrypted automatically on a fresh install.
2. **Site Logins & Passkeys** — Store logins in a dedicated encrypted password manager (**Bitwarden**, **1Password**, or **KeePassXC**) rather than browser profile files or Git.
3. **Zen Mods & Optional `userContent.css`** — Zen Account Sync tracks preferences; if you want a private backup of your Zen Mods list (`zen-themes.json`) or `chrome/userContent.css`, back them up in a **private** repo or encrypted archive (`age`), never public dotfiles.

### Files to NEVER Commit to Public Dotfiles

Never add any of the following Zen profile files to Git:

- `logins.json` — saved credentials
- `key4.db` — encryption key database for saved logins
- `cookies.sqlite` — active session cookies / auth tokens
- `places.sqlite` — full browsing history and bookmarks database
- `prefs.js` — runtime preferences that can contain sync account metadata and tokens

---

## Post-Install Checklist

After `./run` finishes on a fresh Arch machine:

1. **Reboot / log into Hyprland** so enabled system services (`bluetooth`, `docker`, audio/network daemons) take effect.
2. **Install Tmux plugins** — open `tmux` and press `prefix + I` to let TPM fetch and load all plugins.
3. **Set up Zen Browser** — launch Zen and sign into Mozilla/Zen Account Sync + your password manager.
4. **Set up Spotify & Spicy Lyrics** — launch Spotify once and sign in (creates `~/.config/spotify/prefs`), then run `./run spicetify`.
5. **Finalize T3 Code** — open T3 Code, select **Midnight Pine** in theme settings, and fully restart T3 Code (`Ctrl+Q` then relaunch) so the `app.asar` patches are active.
