#!/usr/bin/env bash
# Install vd-sizer for the current user: links the scripts into ~/.local/bin,
# adds an app launcher, and re-applies the last profile at every login.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
bin=$HOME/.local/bin
apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
autostart=${XDG_CONFIG_HOME:-$HOME/.config}/autostart
mkdir -p "$bin" "$apps" "$autostart"

for f in rdres vd-sizer; do
  if [ -e "$bin/$f" ] && [ ! -L "$bin/$f" ]; then
    mv "$bin/$f" "$bin/$f.pre-vd-sizer"
    echo "kept your old $bin/$f as $f.pre-vd-sizer"
  fi
  ln -sfn "$here/bin/$f" "$bin/$f"
done

cat >"$apps/vd-sizer.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=vd-sizer
Comment=Tray icon to toggle the desktop between default and ultrawide
Exec=$bin/vd-sizer
Icon=video-display
Categories=Utility;Settings;
Terminal=false
EOF

cat >"$autostart/vd-sizer.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=vd-sizer
Comment=Tray icon to toggle the desktop between default and ultrawide
Exec=$bin/vd-sizer
Icon=video-display
X-GNOME-Autostart-enabled=true
NoDisplay=true
EOF

cat >"$autostart/vd-sizer-restore.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=vd-sizer restore
Comment=Re-apply the last vd-sizer profile at login
Exec=sh -c 'sleep 5; $bin/rdres restore'
X-GNOME-Autostart-enabled=true
NoDisplay=true
EOF

echo "installed. The vd-sizer tray icon starts at login; start it now with: vd-sizer &"
