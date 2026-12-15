# Changelog

## 1.1.1 — 2026-12-15

- Fixed a null-model crash in the state indicators: the task model is torn down before the
  task item itself, and every access to `IsActive`, `IsMinimized` and `IsLauncher` is now
  guarded. This removes the `TypeError: Cannot read property 'IsActive' of null` messages
  that were written to the journal while tasks were closed.

## 1.1.0 — 2026-12-14

- Added minimal Dot, Double dots, Line, Badge, Bracket, and Glow styles for KDE Plasma 6.8.4.
- Added open, multiple, active, minimized, background, and pinned states.
- Added unread notification, numeric count, optional connectivity status, and EUID-0 admin indicators.
- Added native KDE job progress, paused, and failed bars.
- Added attention and startup/custom-working indicators.
- Preserved stock task decorations as a configuration option.
- Added safe Arch installer, automatic backups, version checks, state-test utility, and stock recovery script.
