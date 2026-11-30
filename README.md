# vd-sizer

Resize a headless Linux desktop (GNOME on X11, NVIDIA, HDMI dummy plug) to match
the screen you're remoting in from, for example with RustDesk. It adds a tray
icon to switch between profiles.

- **Left: Default**, 2880×1800 at 2×
- **Right: Ultrawide**, 3440×1440 at 1×

## Why

The NVIDIA driver only accepts modes listed in the output's EDID, so you can't
just `xrandr --addmode 3440x1440`. `rdres` keeps the output at 3840×2160 and
renders the desktop at the size you want through an NVIDIA MetaMode
`ViewPortIn`. It then pins the XRandR monitor to that size so the remote client
captures exactly the desktop.

It also turns off Ubuntu's `x11-randr-fractional-scaling` mutter feature. That
feature picks its own UI scale and ignores `scaling-factor`, which left
everything 3× too big.

## Install

```sh
git clone https://github.com/natejly/vd-sizer && cd vd-sizer && ./install.sh
```

Needs `nvidia-settings`, `xrandr`, `gsettings`, `python3-gi`, and a tray host
that supports StatusNotifierItem (Ubuntu's AppIndicator extension, which is on by
default). The tray talks to it over D-Bus directly, so libappindicator is not
needed.

## Use

Click the monitor icon in the top bar and pick **Default** or **Ultrawide**. The
menu also shows the current size. The tray starts at login, and your last choice
is re-applied then. Or use the command line:

```
rdres default      2880x1800 @ 2x
rdres ultrawide    3440x1440 @ 1x
rdres mac          3024x1890 @ 2x
rdres WxH [scale]  any size
rdres reset        1920x1080 @ 1x
rdres restore      re-apply the last profile (runs at login)
rdres status
```

`rdres` works over SSH as well: it finds the running GNOME session on its own.
