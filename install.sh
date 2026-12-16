#!/usr/bin/env bash
# Install minimal indicators into KDE Plasma's existing task-manager applet.
set -Eeuo pipefail

# A user's pager configuration must not block a curl-piped installation.
export GIT_PAGER=cat

readonly REPO_URL="https://github.com/nizar2004/plasma-taskmanager-indicators.git"
readonly REPO_REF="${PLASMA_INDICATORS_REF:-main}"
readonly RELEASE_VERSION="2.0.0"
readonly PLUGIN_PATH="/usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so"
readonly DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
readonly BACKUP_ROOT="$DATA_HOME/plasma-taskmanager-indicators"
readonly JOBS="${JOBS:-2}"

log() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

if (( EUID == 0 )); then
    die "Run this as your normal Plasma user, not as root. The script uses sudo when needed."
fi

for command_name in pacman plasmashell git python3; do
    command -v "$command_name" >/dev/null 2>&1 || die "Required command not found: $command_name (Arch Linux with KDE Plasma is required)."
done

plasma_version="$(plasmashell --version | awk '{print $2}')"
[[ "$plasma_version" =~ ^6\.[0-9]+\.[0-9]+$ ]] || die "Could not determine a Plasma 6 version from: $plasma_version"

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
patch_relative="patches/plasma-${plasma_version}-taskmanager-indicators.patch"
workdir="$(mktemp -d /tmp/plasma-indicators.XXXXXXXX)"
trap 'rm -rf -- "$workdir"' EXIT

if [[ -n "${PLASMA_INDICATORS_SOURCE_DIR:-}" ]]; then
    source_dir="$PLASMA_INDICATORS_SOURCE_DIR"
elif [[ -f "$script_dir/$patch_relative" ]]; then
    source_dir="$script_dir"
else
    log "Downloading installer sources ($REPO_REF)"
    git clone --depth 1 --branch "$REPO_REF" "$REPO_URL" "$workdir/repository"
    source_dir="$workdir/repository"
fi

patch_file="$source_dir/$patch_relative"
if [[ ! -f "$patch_file" ]]; then
    warn "This repository currently ships patches for these Plasma versions:"
    find "$source_dir/patches" -maxdepth 1 -name 'plasma-*-taskmanager-indicators.patch' \
        -printf '  %f\n' 2>/dev/null | sed -E 's/plasma-([^-]+)-.*/  \1/' || true
    die "No patch is available for Plasma $plasma_version. No system files were changed."
fi

log "Checking administrator access"
sudo -v

if [[ "${PLASMA_INDICATORS_SKIP_DEPS:-0}" != 1 ]]; then
    log "Installing build dependencies with pacman"
    sudo pacman -S --needed --noconfirm \
        base-devel git cmake ninja extra-cmake-modules intltool \
        wayland-protocols kdoctools kde-cli-tools qt6-declarative qt6-5compat \
        polkit-qt6 plasma-desktop plasma-workspace libksysguard python-dbus
else
    log "Skipping dependency installation (PLASMA_INDICATORS_SKIP_DEPS=1)"
fi

log "Downloading KDE Plasma Desktop source tag v$plasma_version"
git clone --depth 1 --branch "v$plasma_version" \
    https://invent.kde.org/plasma/plasma-desktop.git "$workdir/plasma-desktop"

log "Applying and checking the task-manager patch"
git -C "$workdir/plasma-desktop" apply --check "$patch_file"
git -C "$workdir/plasma-desktop" apply "$patch_file"
git -C "$workdir/plasma-desktop" diff --check

log "Configuring the existing Plasma Desktop project"
cmake -S "$workdir/plasma-desktop" -B "$workdir/build" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DBUILD_TESTING=OFF

log "Building only org.kde.plasma.taskmanager (JOBS=$JOBS)"
cmake --build "$workdir/build" --target org.kde.plasma.taskmanager -j"$JOBS"
built_plugin="$workdir/build/bin/plasma/applets/org.kde.plasma.taskmanager.so"
[[ -s "$built_plugin" ]] || die "The build completed without producing $built_plugin"

backup_dir="$BACKUP_ROOT/backups/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup_dir"
cp -a "$PLUGIN_PATH" "$backup_dir/org.kde.plasma.taskmanager.so.previous"
cp -a "$built_plugin" "$backup_dir/org.kde.plasma.taskmanager.so.patched"
cp -a "$patch_file" "$backup_dir/"
if [[ -f "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" ]]; then
    cp -a "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" \
        "$backup_dir/plasma-org.kde.plasma.desktop-appletsrc.before"
fi
(
    cd "$backup_dir"
    sha256sum org.kde.plasma.taskmanager.so.previous \
        org.kde.plasma.taskmanager.so.patched \
        "$(basename "$patch_file")" > SHA256SUMS
)

log "Installing the patched plugin atomically (backup: $backup_dir)"
sudo -v
sudo install -m 0755 "$built_plugin" "$PLUGIN_PATH.plasma-indicators-new"
sudo mv "$PLUGIN_PATH.plasma-indicators-new" "$PLUGIN_PATH"

configure_applets() {
    local containment applet
    local -a targets config_args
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
        log "Enabling indicators for containment $containment, applet $applet"
        kwriteconfig6 --notify "${config_args[@]}" --key minimalIndicators true
        # Required for the other-workspace/activity background edge marker.
        kwriteconfig6 --notify "${config_args[@]}" --key showOnlyCurrentDesktop false
        kwriteconfig6 --notify "${config_args[@]}" --key showOnlyCurrentActivity false
        kwriteconfig6 --notify "${config_args[@]}" --key showOnlyCurrentScreen false
    done
}
configure_applets

restore_after_failure() {
    warn "Restoring the previous plugin because plasmashell did not restart cleanly"
    sudo install -m 0755 "$backup_dir/org.kde.plasma.taskmanager.so.previous" \
        "$PLUGIN_PATH.plasma-indicators-rollback" || true
    sudo mv "$PLUGIN_PATH.plasma-indicators-rollback" "$PLUGIN_PATH" || true
    systemctl --user restart plasma-plasmashell.service || true
}

if [[ "${PLASMA_INDICATORS_NO_RESTART:-0}" == 1 ]]; then
    warn "Restart skipped. Run: systemctl --user restart plasma-plasmashell.service"
else
    log "Restarting plasmashell (applications and KWin stay running)"
    if ! systemctl --user restart plasma-plasmashell.service; then
        restore_after_failure
        die "plasmashell restart failed; the previous plugin was restored."
    fi
    sleep 3
    if ! systemctl --user is-active --quiet plasma-plasmashell.service; then
        restore_after_failure
        die "plasmashell is not active; the previous plugin was restored."
    fi
fi

install -m 0755 "$source_dir/test-indicators.py" "$BACKUP_ROOT/test-indicators.py"

cat > "$BACKUP_ROOT/installed.conf" <<EOF
repository=$REPO_URL
reference=$REPO_REF
release=$RELEASE_VERSION
plasma_version=$plasma_version
patch_sha256=$(sha256sum "$patch_file" | cut -d' ' -f1)
plugin_sha256=$(sha256sum "$built_plugin" | cut -d' ' -f1)
backup_dir=$backup_dir
installed_at=$(date --iso-8601=seconds)
EOF

printf '\n\033[1;32mInstallation complete.\033[0m\n'
printf 'Backup: %s\n' "$backup_dir"
printf 'Test:   python3 %q google-chrome.desktop 5\n' "$BACKUP_ROOT/test-indicators.py"
printf 'Focus:  Icons-Only Task Manager > Configure > Appearance > Focused window mark\n'
printf 'Remove: curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/uninstall.sh | bash\n'
