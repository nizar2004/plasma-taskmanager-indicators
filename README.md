# Plasma Task Manager Indicators

Minimal, low-noise geometric app-state indicators for **KDE Plasma 6's existing Icons-Only Task Manager** on Arch Linux.

This project patches KDE's existing `org.kde.plasma.taskmanager` component, which is used by `org.kde.plasma.icontasks`. It does **not** add a standalone plasmoid, replace the panel, or move the applet automatically. Release 2.0.0 adds vertical-dock **inner-edge** geometry while preserving the horizontal-panel behavior from 1.x.

![Horizontal indicator preview](assets/panel-preview.png)

![Vertical inner-edge preview](assets/vertical-panel-preview.png)

*Vertical preview: numerical count badge, paused amber progress bar, loading spinner, and muted edge markers on the real right-edge panel.*

## Release status

- **Current release:** 2.0.0
- **Supported Plasma source:** 6.8.4 (`v6.8.4`, commit `01c1dbab35ac4c89d0235ef0420924f2c8b0f6ad`)
- **Target:** existing `org.kde.plasma.icontasks` applet
- **Build target:** existing `org.kde.plasma.taskmanager` plugin

Plasma 6.8 embeds the Task Manager QML in this plugin:

```text
/usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so
```

The `org.kde.plasma.icontasks` directory under `/usr/share/plasma/plasmoids` contains metadata only, so installing a QML override there does not replace the implementation.

## One-command installation

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/install.sh | bash
```

The installer:

1. Detects the running Plasma version and refuses unsupported versions before changing system files.
2. Installs the required Arch build packages.
3. Downloads the matching official KDE source tag.
4. Applies the versioned patch and builds **only** `org.kde.plasma.taskmanager`.
5. Backs up the current plugin and panel configuration.
6. Atomically installs the patched plugin.
7. Enables minimal indicators for every configured `org.kde.plasma.icontasks` applet.
8. Sets the desktop, activity, and screen filters to `false` so background-state markers remain visible.
9. Restarts `plasmashell`, leaving KWin and applications running.
10. Restores the previous plugin automatically if `plasmashell` cannot restart.

**Do not install the 6.8.4 binary over another Plasma release.** A `plasma-desktop` package upgrade can overwrite the patched plugin; rebuild against the new matching source tag instead.

To inspect the installer before running it:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/install.sh -o install.sh
less install.sh
bash install.sh
```

## Vertical inner-edge design

The renderer activates only when `tasksRoot.vertical` is true. In a vertical panel:

- A **left-edge** panel puts marks on the icon's right/inner side.
- A **right-edge** panel puts marks on the icon's left/inner side.
- Reverse mode swaps the coordinate-space edge so the physical inner edge remains correct.
- No text labels or permanent icon tiles are added.
- Blue/cyan is reserved for the active state and active progress treatment; other marks use muted gray, amber, red, or an application-supplied status color.

The required vertical styles are:

- **Inner Edge Bar** — active window and progress track.
- **Double Stacked Dots** — multiple open windows.
- **Edge Dot** — background window.
- **Numerical Badge** — unread count at the inner corner.
- **Dimmed Edge** — minimized window, with a dimmed icon.

### State mapping

| State | Horizontal panel | Vertical panel |
|---|---|---|
| Open, one window | One bottom dot | Faint dashed inner-edge segments |
| Multiple windows | Two bottom dots | Double stacked inner-edge dots |
| Active/focused | Light bottom line, Bracket, or Glow | Cyan inner-edge bar |
| Minimized | Muted bottom line | Dimmed icon plus muted Dimmed Edge |
| Background | Offset muted side dot | Muted Edge Dot |
| Notification | Small activity dot | Compact inner-edge notification dot |
| Count badge | Compact numeric badge | Numerical Badge at the inner corner |
| Status indicator | Cyan or application-colored dot | Compact application-colored inner-edge dot |
| Attention needed | Amber attention dot | Amber lower inner-corner dot |
| Task progress | Cyan bottom bar | Cyan vertical Inner Edge Bar |
| Task paused | Amber bottom bar | Amber vertical Inner Edge Bar |
| Error/failed | Red bottom bar | Red vertical Inner Edge Bar |
| App loading | Frame-edge rotating arc | Compact inner-edge rotating spinner |
| Pinned, not running | Muted top-center dot | Muted top-center dot |
| Admin/elevated | Small lock | Small lock |

Progress takes precedence over the ordinary window-state mark. A numerical badge suppresses duplicate notification/status dots. Active and minimized states take precedence over background/open marks.

The horizontal renderer remains in `TaskStateIndicators.qml`; vertical progress is rendered once by that component rather than by both the state and progress overlays.

### Background-state detection

Background state is calculated per task using:

- `VirtualDesktops` compared with `virtualDesktopInfo.currentDesktopByScreenGeometry(model.ScreenGeometry)`;
- activity membership, where an empty `model.Activities` list means all activities; and
- the task's screen geometry compared with the panel containment's screen geometry.

For background tasks to remain visible, the applet must use:

```text
showOnlyCurrentDesktop=false
showOnlyCurrentActivity=false
showOnlyCurrentScreen=false
```

The installer writes these values for every configured Icons-Only Task Manager applet.

## What is automatic?

Window state, grouping, pinning, admin elevation, launching, attention, Unity unread counts, Plasma unread notifications, and native KDE job running/paused/error states are detected automatically.

KDE has **no generic API** that can determine whether every arbitrary application is online. Applications can report that optional state through the launcher extension documented in [`docs/LAUNCHER-API.md`](docs/LAUNCHER-API.md). Explicit busy, status, and progress states are also available there.

## Appearance settings

Open **Icons-Only Task Manager → Configure → Appearance**:

- **Use minimal geometric marks around app icons** enables the patch's minimal decoration layer.
- **Focused window mark** selects **Line**, **Bracket**, or **Glow** for horizontal panels.

Vertical panels use the dedicated inner-edge active bar regardless of the horizontal focus-style selection. Turning minimal indicators off restores stock task backgrounds and the stock progress presentation.

## Exact modified paths

The source patch is limited to the existing upstream Task Manager component:

```text
applets/taskmanager/qml/TaskStateIndicators.qml
applets/taskmanager/qml/TaskStateModel.qml
applets/taskmanager/qml/Task.qml
applets/taskmanager/qml/TaskBadgeOverlay.qml
applets/taskmanager/qml/TaskProgressOverlay.qml
applets/taskmanager/qml/ConfigAppearance.qml
applets/taskmanager/qml/main.qml
applets/taskmanager/main.xml
applets/taskmanager/CMakeLists.txt
applets/taskmanager/backend.h
applets/taskmanager/backend.cpp
applets/taskmanager/smartlauncherbackend.h
applets/taskmanager/smartlauncherbackend.cpp
applets/taskmanager/smartlauncheritem.h
applets/taskmanager/smartlauncheritem.cpp
```

The released unified patch is:

```text
patches/plasma-6.8.4-taskmanager-indicators.patch
```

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

This displays a numerical count badge, online status, paused progress, attention marker, and loading indicator for five seconds, then clears all test values. Replace `google-chrome.desktop` with another installed application's desktop ID.

The test requires Python's `dbus` module (`python-dbus` on Arch) and an application present in the Task Manager. Plasma's notification badge and Do Not Disturb settings can suppress count/notification badges; disable those settings temporarily when testing those two states.

## Reload and diagnose

The preferred reload on this Arch installation is:

```bash
systemctl --user restart plasma-plasmashell.service
systemctl --user is-active plasma-plasmashell.service
```

A clean manual Plasma reload is:

```bash
kquitapp6 plasmashell && kstart6 plasmashell
```

On systems where KDE ships the command as `kstart` rather than `kstart6`, use:

```bash
kquitapp6 plasmashell && kstart plasmashell
```

Inspect relevant errors:

```bash
journalctl --user-unit=plasma-plasmashell.service \
  --since '-2 minutes' --no-pager -o cat |
  grep -E 'TaskState|TaskProgress|TaskBadge|Task\.qml|ReferenceError|TypeError|Cannot read property|Could not convert'
```

No output from that final `grep` is expected.

## Manual Arch build, backup, and deployment

Use the source version matching the installed Plasma version. This patch targets `v6.8.4`.

```bash
sudo pacman -S --needed base-devel git cmake ninja extra-cmake-modules \
  intltool wayland-protocols kdoctools kde-cli-tools \
  qt6-declarative qt6-5compat polkit-qt6 \
  plasma-desktop plasma-workspace libksysguard python-dbus

git clone --depth 1 --branch v6.8.4 \
  https://invent.kde.org/plasma/plasma-desktop.git /tmp/plasma-desktop
cd /tmp/plasma-desktop

git apply /path/to/plasma-taskmanager-indicators/patches/plasma-6.8.4-taskmanager-indicators.patch
git diff --check

cmake -S . -B /tmp/plasma-desktop-build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=/usr \
  -DBUILD_TESTING=OFF
cmake --build /tmp/plasma-desktop-build \
  --target org.kde.plasma.taskmanager -j2
```

Back up the installed plugin and panel configuration before deployment:

```bash
backup="$HOME/.local/share/plasma-taskmanager-indicators/manual-backup/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup"
cp -a /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so \
  "$backup/org.kde.plasma.taskmanager.so.previous"
cp -a "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" \
  "$backup/plasma-org.kde.plasma.desktop-appletsrc.before"
```

Deploy atomically:

```bash
sudo install -m 0755 \
  /tmp/plasma-desktop-build/bin/plasma/applets/org.kde.plasma.taskmanager.so \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so.new
sudo mv \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so.new \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so

systemctl --user restart plasma-plasmashell.service
```

Enable the required settings for a given containment/applet pair. Change `2` and `33` to the target IDs:

```bash
cfg=(--file plasma-org.kde.plasma.desktop-appletsrc
  --group Containments --group 2 --group Applets --group 33
  --group Configuration --group General)

kwriteconfig6 --notify "${cfg[@]}" --key minimalIndicators true
kwriteconfig6 --notify "${cfg[@]}" --key activeIndicatorStyle 0
kwriteconfig6 --notify "${cfg[@]}" --key showOnlyCurrentDesktop false
kwriteconfig6 --notify "${cfg[@]}" --key showOnlyCurrentActivity false
kwriteconfig6 --notify "${cfg[@]}" --key showOnlyCurrentScreen false
```

## Rollback and stock recovery

Restore the saved previous plugin atomically:

```bash
backup="$HOME/.local/share/plasma-taskmanager-indicators/manual-backup/YYYYMMDD-HHMMSS"
sudo install -m 0755 "$backup/org.kde.plasma.taskmanager.so.previous" \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so.rollback
sudo mv \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so.rollback \
  /usr/lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so

systemctl --user restart plasma-plasmashell.service
```

Restore the stock Arch package:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/uninstall.sh | bash
```

The uninstaller reinstalls `plasma-desktop` and restarts `plasmashell`. Installer backups remain under:

```text
~/.local/share/plasma-taskmanager-indicators/backups/
```

After uninstalling, restore KDE's default desktop/activity/screen filters in **Task Manager → Configure → Behavior** if desired.

## Installer options

```bash
# Use more parallel build jobs (default: 2)
JOBS=4 bash install.sh

# Install without restarting plasmashell
PLASMA_INDICATORS_NO_RESTART=1 bash install.sh

# Skip pacman dependency installation (advanced)
PLASMA_INDICATORS_SKIP_DEPS=1 bash install.sh

# Use a local checkout as the source of the repository files
PLASMA_INDICATORS_SOURCE_DIR="$PWD" bash install.sh
```

When piping to `bash`, place environment assignments before `bash`, for example:

```bash
curl -fsSL https://raw.githubusercontent.com/nizar2004/plasma-taskmanager-indicators/main/install.sh | JOBS=4 bash
```

## Repository layout

```text
install.sh                         Safe Arch installer
uninstall.sh                       Stock-package recovery
test-indicators.py                 Launcher-state demonstration
patches/                           Versioned KDE source patches
assets/panel-preview.png           Horizontal indicator preview
assets/vertical-panel-preview.png  Real vertical inner-edge preview
docs/LAUNCHER-API.md               Optional application-state API
CHANGELOG.md                       Release history
LICENSE                            GPL-2.0-or-later
```

## License

GPL-2.0-or-later, matching the patched KDE Plasma Desktop components.
