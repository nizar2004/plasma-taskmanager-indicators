#!/usr/bin/env bash
# Restore Arch Linux's packaged KDE task-manager plugin.
set -Eeuo pipefail

if (( EUID == 0 )); then
    printf 'Run this as your normal Plasma user, not as root.\n' >&2
    exit 1
fi

for command_name in pacman plasmashell python3 kwriteconfig6; do
    command -v "$command_name" >/dev/null 2>&1 || {
        printf 'Required command not found: %s\n' "$command_name" >&2
        exit 1
    }
done

printf '\033[1;36m==>\033[1;37m Restoring the stock plasma-desktop package\n'
sudo pacman -S --noconfirm plasma-desktop

printf '\033[1;36m==>\033[1;37m Restoring KDE default task filters\n'
mapfile -t targets < <(python3 - <<'PY'
from pathlib import Path
import re

path = Path.home() / ".config/plasma-org.kde.plasma.desktop-appletsrc"
if not path.exists():
    raise SystemExit(0)
group = None
plugin = None
for raw in path.read_text().splitlines() + [""]:
    line = raw.strip()
    if line.startswith("[") or not line:
        if group and plugin == "org.kde.plasma.icontasks":
            print(f"{group[0]}:{group[1]}")
        group = None
        plugin = None
        match = re.fullmatch(r"\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]", line)
        if match:
            group = match.groups()
    elif line.startswith("plugin="):
        plugin = line.split("=", 1)[1]
PY
)

for target in "${targets[@]}"; do
    IFS=: read -r containment applet <<< "$target"
    config_args=(--file plasma-org.kde.plasma.desktop-appletsrc
        --group Containments --group "$containment"
        --group Applets --group "$applet"
        --group Configuration --group General)
    kwriteconfig6 --notify "${config_args[@]}" --key showOnlyCurrentDesktop true
    kwriteconfig6 --notify "${config_args[@]}" --key showOnlyCurrentActivity true
    kwriteconfig6 --notify "${config_args[@]}" --key showOnlyCurrentScreen false
done

printf '\033[1;36m==>\033[1;37m Restarting plasmashell\n'
systemctl --user restart plasma-plasmashell.service
sleep 3
systemctl --user is-active --quiet plasma-plasmashell.service

rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/plasma-taskmanager-indicators/installed.conf"

printf '\033[1;32mStock task manager restored.\033[0m\n'
printf 'Backups were kept in %s/plasma-taskmanager-indicators/backups.\n' \
    "${XDG_DATA_HOME:-$HOME/.local/share}"
