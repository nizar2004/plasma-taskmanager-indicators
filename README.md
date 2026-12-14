# Plasma Task Manager Indicators

Minimal, pixel-aligned geometric app-state indicators for **KDE Plasma 6’s existing Icons-Only Task Manager** on Arch Linux.

This is a patch to KDE’s existing `org.kde.plasma.taskmanager` applet—**not** a new plasmoid, dock, or panel replacement. It follows the *Linux Taskbar App State Indicators — Design Specification Sheet v1.1.0* style: small marks around the app icon’s invisible frame, without covering the icon with permanent tiles or busy overlays.

![Installed indicator preview](assets/panel-preview.png)

## One-command installation

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/install.sh | bash
```

The installer:

1. Detects the running Plasma version.
2. Installs the required Arch build packages.
3. Downloads the matching official KDE source tag.
4. Applies the patch and builds **only** `org.kde.plasma.taskmanager`.
5. Backs up the current plugin and panel configuration.
6. Atomically installs the patched plugin.
7. Enables indicators for every configured `org.kde.plasma.icontasks` applet.
8. Restarts `plasmashell`, leaving KWin and your applications running.
9. Restores the previous plugin automatically if `plasmashell` cannot restart.

**Currently supported source version: Plasma 6.8.4.** The installer refuses unsupported versions without changing system files. Do not install the 6.8.4 binary over another Plasma release.

To inspect the script before running it:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/install.sh -o install.sh
less install.sh
bash install.sh
```

## Indicator states

| State | Source | Visual mark |
|---|---|---|
| Open, one window | KDE task model | One bottom dot |
| Multiple windows | Group child count ≥ 2 | Two bottom dots |
| Active/focused | `IsActive` | Light line, Bracket, or Glow |
| Minimized | `IsMinimized` | Muted bottom line |
| Another workspace | `VirtualDesktops` versus current desktop | Offset side dot |
| Notification | Unread Plasma notification or optional launcher property | Small activity dot |
| Count badge | Unity Launcher `count` / `count-visible` | Compact numeric badge |
| Online/connected status | Optional launcher `status` / `status-color` | Cyan or custom colored dot |
| Pinned, not running | Launcher with no window or startup item | Top-center muted dot |
| Admin/elevated | Window process effective UID 0 | Small lock |
| Progress | Native KDE job or Unity progress | Cyan bottom bar |
| Paused | Suspended KDE job or `progress-state=paused` | Amber bottom bar |
| Error/failed | KDE job error or `progress-state=error` | Red bottom bar |
| Alert/attention | `IsDemandingAttention` or Unity `urgent` | Amber attention dot |
| Working/launching | `IsStartup` or optional `working=true` | Frame-edge rotating arc |

Progress takes precedence over the bottom window mark. Numeric badges suppress duplicate notification/status dots. Active and minimized states take precedence over background/running dots.

### What is automatic?

Window state, grouping, pinning, admin elevation, launching, attention, Unity unread counts, Plasma unread notifications, and native KDE job running/paused/error states are detected automatically.

KDE has **no generic API** that can determine whether every arbitrary app is online. Applications can report that optional state through the launcher extension documented in [`docs/LAUNCHER-API.md`](docs/LAUNCHER-API.md). A custom busy state and explicit progress state are also available there.

## Appearance settings

Open **Icons-Only Task Manager → Configure → Appearance**:

- **Use minimal geometric marks around app icons** toggles the patch’s minimal decoration layer.
- **Focused window mark** selects **Line**, **Bracket**, or **Glow**.

Line is the default. Turning minimal indicators off restores the stock task backgrounds and stock-style progress presentation.

The installer sets `showOnlyCurrentDesktop=false` for Icons-Only Task Manager applets because windows on another workspace must remain visible for the Background side-dot state to work.

## Test the indicators

After installation:

```bash
python3 ~/.local/share/plasma-taskmanager-indicators/test-indicators.py \
  google-chrome.desktop 5
```

Or, from a repository checkout:

```bash
python3 test-indicators.py google-chrome.desktop 5
```

This displays a count badge, online status, paused progress, alert, and working indicator for five seconds, then clears all test values. Replace `google-chrome.desktop` with another installed application’s desktop ID.

The test requires Python’s `dbus` module (`python-dbus` on Arch) and an app registered in the task manager.

## Reload and diagnose

```bash
systemctl --user restart plasma-plasmashell.service
systemctl --user is-active plasma-plasmashell.service

journalctl --user-unit=plasma-plasmashell.service \
  --since '-2 minutes' --no-pager -o cat
```

To filter for relevant QML errors:

```bash
journalctl --user-unit=plasma-plasmashell.service \
  --since '-2 minutes' --no-pager -o cat |
  grep -E 'TaskState|TaskProgress|TaskBadge|Task\.qml|ReferenceError|TypeError'
```

No output from that final `grep` is expected.

## Uninstall / restore stock KDE

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/uninstall.sh | bash
```

The uninstaller reinstalls Arch’s `plasma-desktop` package and restarts `plasmashell`. Backups remain in:

```text
~/.local/share/plasma-taskmanager-indicators/backups/
```

The Background feature changes the current-desktop filter. After uninstalling, restore KDE’s default through **Task Manager → Configure → Behavior**, or set `showOnlyCurrentDesktop=true` for the applet.

## Installer options

```bash
# Use more parallel build jobs (default: 2)
JOBS=4 bash install.sh

# Install without restarting plasmashell
PLASMA_INDICATORS_NO_RESTART=1 bash install.sh

# Skip pacman dependency installation (advanced)
PLASMA_INDICATORS_SKIP_DEPS=1 bash install.sh

# Build from a local checkout instead of downloading installer sources
PLASMA_INDICATORS_SOURCE_DIR="$PWD" bash install.sh
```

When piping to `bash`, place environment assignments before `bash`, for example:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/install.sh | JOBS=4 bash
```

## Manual build

```bash
sudo pacman -S --needed base-devel git cmake ninja extra-cmake-modules \
  intltool wayland-protocols kdoctools kde-cli-tools \
  qt6-declarative qt6-5compat polkit-qt6 \
  plasma-desktop plasma-workspace libksysguard python-dbus

git clone --depth 1 --branch v6.8.4 \
  https://invent.kde.org/plasma/plasma-desktop.git /tmp/plasma-desktop
cd /tmp/plasma-desktop

git apply "$OLDPWD/patches/plasma-6.8.4-taskmanager-indicators.patch"
git diff --check

cmake -S . -B /tmp/plasma-desktop-build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=/usr \
  -DBUILD_TESTING=OFF
cmake --build /tmp/plasma-desktop-build \
  --target org.kde.plasma.taskmanager -j2

sudo install -m 0755 \
  /tmp/plasma-desktop-build/bin/plasma/applets/org.kde.plasma.taskmanager.so \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so.new
sudo mv \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so.new \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so

systemctl --user restart plasma-plasmashell.service
```

Back up the original plugin before a manual install:

```bash
cp -a /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so \
  ~/org.kde.plasma.taskmanager.so.backup
```

## Modified KDE components

The patch modifies only the existing task-manager implementation:

- `Task.qml`: state precedence, native job-state bindings, invisible frame.
- `TaskStateIndicators.qml`: dots, lines, lock, alert, spinner, Bracket and Glow.
- `TaskProgressOverlay.qml`: running, paused, and failed bars.
- `TaskBadgeOverlay.qml`: compact count badge.
- `TaskStateModel.qml`: shared Plasma notification/job projection.
- `main.qml` and `ConfigAppearance.qml`: model integration and settings.
- `main.xml`: new configuration keys.
- `backend.{h,cpp}`: EUID-0 admin detection.
- `smartlauncher*.{h,cpp}`: optional launcher-state properties.
- `CMakeLists.txt`: includes the new internal QML components.

Plasma 6.8 embeds these QML files in `org.kde.plasma.taskmanager.so`, so the installer builds the existing component instead of dropping an override into `/usr/share`.

## Updates and compatibility

A `plasma-desktop` package upgrade may overwrite the patched plugin. Re-run the installer only if your exact Plasma version is listed as supported. For a new Plasma release, rebase/test the source patch first; do not reuse an old compiled plugin.

## Repository layout

```text
install.sh                         Safe Arch installer
uninstall.sh                       Stock-package recovery
test-indicators.py                 Launcher-state demonstration
patches/                           Versioned KDE source patches
assets/panel-preview.png           Actual installed preview
docs/LAUNCHER-API.md               Optional application-state API
LICENSE                            GPL-2.0-or-later
```

## License

GPL-2.0-or-later, matching the patched KDE Plasma Desktop components.
