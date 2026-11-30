# AGENTS.md

Instructions for coding agents installing, using or changing vd-sizer.

## What it is

Display sizing for RustDesk on a headless GNOME/X11 machine with an NVIDIA GPU
and a dummy plug on `HDMI-0`. There are two profiles:

| Profile | Size | Scale |
|---|---|---|
| `mac` | 3024×1890 (MacBook Pro 14", below the notch) | 2× |
| `ultrawide` | 3440×1440 | 1× |

- `bin/rdres`: bash script that does all the resizing.
- `bin/vd-sizer`: tray icon (Python, `gi` only). It calls `rdres`.
- `install.sh`: links both scripts into `~/.local/bin` and adds a launcher and
  two autostart entries: the tray, and `rdres restore`.

## Installing for a user

1. Check the machine fits before installing:
   - `echo $XDG_SESSION_TYPE` (or `loginctl show-session`) must be `x11`. It
     does not work on Wayland.
   - `nvidia-settings --version` must succeed.
   - `xrandr` must list `HDMI-0 connected` with a `3840x2160` mode. If the port
     or the largest mode differs, change `OUTPUT` and `OUT_W`/`OUT_H` at the top
     of `bin/rdres`.
   - `python3 -c "from gi.repository import Gio"` must succeed.
   - `gnome-extensions list --enabled` should include an AppIndicator extension
     (`ubuntu-appindicators@ubuntu.com` on Ubuntu), or the tray icon won't show.
2. `git clone https://github.com/natejly/vd-sizer && cd vd-sizer && ./install.sh`
3. Start the tray now with `setsid vd-sizer >/dev/null 2>&1 &`. Later it starts
   at login.
4. Verify: `rdres status` prints the size, scale and saved profile, and
   `gdbus call --session --dest org.kde.StatusNotifierWatcher --object-path /StatusNotifierWatcher --method org.freedesktop.DBus.Properties.Get org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems`
   lists `io.github.natejly.VdSizer`.

`install.sh` moves an existing non-symlink `~/.local/bin/rdres` or `vd-sizer`
aside to `*.pre-vd-sizer` and never deletes it.

## Rules

- **Switching a profile changes the user's live screen.** It resizes the desktop
  they, or someone viewing over RustDesk, are looking at right now. Don't run
  `rdres <profile>` to "test" without asking. `rdres status` is read-only and
  always safe.
- **Shared machines:** each X display is a separate login. `rdres` acts on
  `$DISPLAY`, or on the calling user's own GNOME session when `$DISPLAY` is
  unset. Never point it at another user's display.
- Stop only the tray process you started, by PID. The tray holds the bus name
  `io.github.natejly.VdSizer`, so a second copy exits on its own.
- Don't add sudo steps, xorg.conf edits or display-manager restarts. A restart
  logs out every user on the machine. The whole design avoids root.

## How rdres works, and the traps

The order inside `set_mode` matters. Each step exists because of a failure:

1. `no_fractional`: removes `x11-randr-fractional-scaling` from
   `org.gnome.mutter experimental-features`. With it on, mutter picks its own UI
   scale (it chose 3×) and ignores `scaling-factor`. Flipping it makes mutter
   re-apply its monitor config, so it must run first.
2. `mutter_scale`: sets the logical-monitor scale through
   `org.gnome.Mutter.DisplayConfig.ApplyMonitorsConfig` on the real
   `3840x2160@60` mode. On X11 this, not `scaling-factor`, is what sets the UI
   scale. It re-applies the mode, so it runs before the MetaMode.
3. `nvidia-settings --assign CurrentMetaMode=... {ViewPortIn=WxH, ViewPortOut=...}`:
   the desktop renders at W×H while the output stays at 3840×2160. The NVIDIA
   driver refuses non-EDID modes, so `xrandr --newmode/--addmode` fails with
   `BadMatch`. Don't go back to that.
4. `fix_monitor`: pins the XRandR monitor to W×H. Otherwise RustDesk captures
   at the ViewPortOut aspect and shows black bars.
5. `set_scale`: sets `scaling-factor` and `Xft.dpi` (96 × scale) for apps.

Width and height are rounded to even numbers, because NVENC rejects odd sizes
and RustDesk then falls back to software encoding. The last profile is saved in
`~/.config/vd-sizer/last`, and `rdres restore` re-runs it.

## Changing things

- **New profile:** add a case in `bin/rdres` (`set_mode W H SCALE; save NAME`),
  add the usage line in the header comment (the help prints lines 2–11; adjust
  the range), and add a `PROFILES` entry in `bin/vd-sizer`.
- **The tray** speaks `org.kde.StatusNotifierItem` and `com.canonical.dbusmenu`
  directly through `Gio`, because libappindicator typelibs aren't installed by
  default. Keep it dependency-free. After changing menu state, call
  `refresh()`, which bumps the revision and emits `LayoutUpdated`.
- **Checks before committing:** `bash -n bin/rdres` and
  `python3 -m py_compile bin/vd-sizer`, then delete `bin/__pycache__`.
- The repo is public. Don't commit personal details, hostnames, Tailscale
  addresses or emails.
