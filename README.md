- [ ] Add a nice README.md here by December 1st
- [ ] it should contain:
  - [ ] Project Description
  - [ ] Requirements
  - [ ] Installation Instructions
  - [ ] Proper table form Keybinds
  - [ ] Previews/Screenshots of my setup
  - [ ] Maintenance Notes
  - [ ] Topics/Tags
  - [ ] License/Disclaimer (figure out the License part)

## T3 Code Custom Setup Restore

Restore the `Midnight Pine` theme, keybindings, UI settings, and `app.asar` patches on a fresh machine (or re-patch after a `t3code-nightly` update):

```bash
# 1. Link theme, keybindings, and client UI settings into ~/.t3/userdata/
~/dotfiles/t3code-custom/install.sh

# 2. Reapply T3 Code app.asar patches (DOM glass context menu, Nightly artwork, Thread Details stay-open)
sudo python3 ~/dotfiles/t3code-custom/patch-t3code.py
```

Useful patcher commands:
- Check patch status without modifying anything: `python3 ~/dotfiles/t3code-custom/patch-t3code.py --check`
- Revert `app.asar` from backup: `sudo python3 ~/dotfiles/t3code-custom/patch-t3code.py --restore`

After restoring on a fresh machine, select **Midnight Pine** in T3 Code theme settings and fully restart T3 Code (`Ctrl+Q` then relaunch) for `app.asar` patches to take effect.
