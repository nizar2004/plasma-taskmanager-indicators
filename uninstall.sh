#!/usr/bin/env bash
# Restore Arch Linux's packaged KDE task-manager plugin.
set -Eeuo pipefail

if (( EUID == 0 )); then
    printf 'Run this as your normal Plasma user, not as root.\n' >&2
    exit 1
fi

printf '\033[1;36m==>\033[0m Restoring the stock plasma-desktop package\n'
sudo pacman -S --noconfirm plasma-desktop

printf '\033[1;36m==>\033[0m Restarting plasmashell\n'
systemctl --user restart plasma-plasmashell.service
sleep 3
systemctl --user is-active --quiet plasma-plasmashell.service

rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/plasma-taskmanager-indicators/installed.conf"

printf '\n\033[1;32mStock task manager restored.\033[0m\n'
printf 'Backups were kept in %s/plasma-taskmanager-indicators/backups.\n' \
    "${XDG_DATA_HOME:-$HOME/.local/share}"
printf '%s\n' 'The installer enabled other-desktop tasks for the Background indicator.'
printf '%s\n' "To restore KDE's default current-desktop filter, use Task Manager > Configure > Behavior,"
printf '%s\n' 'or set showOnlyCurrentDesktop=true for the relevant applet with kwriteconfig6.'
