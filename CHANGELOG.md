# Changelog

## 2.0.0 — 2026-12-16

- Added a dedicated vertical-panel renderer to the existing Icons-Only Task Manager; no standalone plasmoid or panel replacement was introduced.
- Added vertical inner-edge geometry with correct left-edge, right-edge, and reverse-mode orientation.
- Added the Inner Edge Bar, Double Stacked Dots, Edge Dot, Numerical Badge, and Dimmed Edge visual styles.
- Added vertical Open, Multiple, Active, Minimized, Background, Notification, Count Badge, Status, Attention, Progress, Paused, Error/Failed, and App Loading states.
- Moved numerical count badges to the vertical inner corner and kept compact status/notification/attention markers.
- Rendered vertical progress exactly once through `TaskStateIndicators.qml`; horizontal progress remains in `TaskProgressOverlay.qml`.
- Preserved the existing horizontal-panel mark behavior and stock progress/frame behavior when minimal indicators are disabled.
- Improved background detection with screen-aware current-desktop lookup, activity membership, and panel/window screen geometry comparison.
- Hardened task-state bindings against a null or partially torn-down task model and fixed undefined launcher-only screen geometry.
- Updated the installer to set `showOnlyCurrentDesktop`, `showOnlyCurrentActivity`, and `showOnlyCurrentScreen` to `false` so background-state markers remain available.
- Rebuilt and verified the existing `org.kde.plasma.taskmanager` plugin on Plasma 6.8.4, including the vertical numerical badge and state markers on a real right-edge panel.

## 1.1.1 — 2026-12-15

- Fixed a null-model crash in the state indicators: the task model is torn down before the task item itself, and every access to `IsActive`, `IsMinimized` and `IsLauncher` is now guarded. This removed the `TypeError: Cannot read property 'IsActive' of null` messages that were written to the journal while tasks were closed.

## 1.1.0 — 2026-12-14

- Added minimal Dot, Double dots, Line, Badge, Bracket, and Glow styles for KDE Plasma 6.8.4.
- Added open, multiple, active, minimized, background, and pinned states.
- Added unread notification, numeric count, optional connectivity status, and EUID-0 admin indicators.
- Added native KDE job progress, paused, and failed bars.
- Added attention and startup/custom-working indicators.
- Preserved stock task decorations as a configuration option.
- Added safe Arch installer, automatic backups, version checks, state-test utility, and stock recovery script.
