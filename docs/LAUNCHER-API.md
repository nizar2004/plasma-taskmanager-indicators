# Optional Launcher State API

The patch retains KDE’s existing Unity LauncherEntry support and adds optional properties to the same D-Bus signal. Applications that do not use these properties continue to work normally.

- Signal: `com.canonical.Unity.LauncherEntry.Update`
- Common object path: `/com/canonical/Unity/LauncherEntry`
- Arguments: application URI and a `a{sv}` property map
- Application URI: `application://your-application.desktop`

Unknown properties are ignored by stock Plasma, so these names can be used without affecting the standard Unity properties.

## Standard properties retained

| Property | Type | Meaning |
|---|---|---|
| `count` | integer | Unread count |
| `count-visible` | boolean | Show the count badge |
| `progress` | double, 0.0–1.0 | Job completion |
| `progress-visible` | boolean | Show progress |
| `urgent` | boolean | Attention required |

## Added properties

| Property | D-Bus type | Values / behavior |
|---|---|---|
| `notification` | boolean | Shows an unread-activity dot when no numeric badge replaces it |
| `status` | string | Nonempty enables the status dot; recognized labels include `online`, `connected`, `busy`, `away`, and `offline` |
| `status-color` | string | Optional CSS/QML color such as `#22d3ee`; overrides the label’s default color |
| `progress-state` | string | `running`, `paused`, or `error`; `suspended` and `failed` are accepted aliases |
| `working` | boolean | Shows the frame-edge working spinner |

Set `progress-visible=true` for `progress-state` to display a bar. `running` is cyan, `paused` amber, and `error` red.

Default status colors:

- `online` / `connected`: cyan
- `busy`: red
- `away`: amber
- `offline`: muted gray
- Other nonempty labels: cyan unless `status-color` is provided

Notification indicators respect KDE’s task-manager badge and Do Not Disturb settings. Status dots describe application connectivity and are not notifications.

## Example

The included test utility sends every optional property and then clears it:

```bash
python3 test-indicators.py google-chrome.desktop 5
```

The important update map is equivalent to:

```python
{
    "count": 1,
    "count-visible": True,
    "notification": True,
    "status": "online",
    "status-color": "#22d3ee",
    "progress": 0.45,
    "progress-visible": True,
    "progress-state": "paused",
    "urgent": True,
    "working": True,
}
```

Values must be D-Bus variants with their actual declared types. Use `dbus.Boolean`, `dbus.Double`, `dbus.String`, and `dbus.Int64` when using Python’s `dbus` package.

To clear optional states, send:

```python
{
    "count-visible": False,
    "notification": False,
    "status": "",
    "status-color": "",
    "progress-visible": False,
    "progress-state": "running",
    "urgent": False,
    "working": False,
}
```

KDE also clears a launcher’s entry when the D-Bus service that announced it disappears.

## Native alternatives

Applications do not need this extension for:

- Window open, grouped, focused, minimized, pinned, or workspace state
- Launch/startup state
- Window attention state
- Effective-UID-0 admin detection
- Unity unread count badges
- Native Plasma unread notifications
- Native KDE JobView running, suspended, percentage, and failed states
