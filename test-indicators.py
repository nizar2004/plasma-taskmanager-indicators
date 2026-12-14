#!/usr/bin/env python3
"""Exercise the patched KDE task manager's optional Unity launcher states."""
import dbus
import sys
import time

app = sys.argv[1] if len(sys.argv) > 1 else "google-chrome.desktop"
seconds = float(sys.argv[2]) if len(sys.argv) > 2 else 5.0
app = app.removesuffix(".desktop")
uri = f"application://{app}.desktop"
bus = dbus.SessionBus()
path = "/com/canonical/Unity/LauncherEntry"
interface = "com.canonical.Unity.LauncherEntry"


def update(properties):
    message = dbus.lowlevel.SignalMessage(path, interface, "Update")
    message.append(uri, dbus.Dictionary(properties, signature="sv"), signature="sa{sv}")
    bus.send_message(message)
    bus.flush()


try:
    update({
        "count": dbus.Int64(1, variant_level=1),
        "count-visible": dbus.Boolean(True, variant_level=1),
        "notification": dbus.Boolean(True, variant_level=1),
        "status": dbus.String("online", variant_level=1),
        "status-color": dbus.String("#22d3ee", variant_level=1),
        "progress": dbus.Double(0.45, variant_level=1),
        "progress-visible": dbus.Boolean(True, variant_level=1),
        "progress-state": dbus.String("paused", variant_level=1),
        "urgent": dbus.Boolean(True, variant_level=1),
        "working": dbus.Boolean(True, variant_level=1),
    })
    print(f"Showing test indicators for {app}.desktop for {seconds:g} seconds…")
    time.sleep(seconds)
finally:
    update({
        "count-visible": dbus.Boolean(False, variant_level=1),
        "notification": dbus.Boolean(False, variant_level=1),
        "status": dbus.String("", variant_level=1),
        "status-color": dbus.String("", variant_level=1),
        "progress-visible": dbus.Boolean(False, variant_level=1),
        "progress-state": dbus.String("running", variant_level=1),
        "urgent": dbus.Boolean(False, variant_level=1),
        "working": dbus.Boolean(False, variant_level=1),
    })
    bus.flush()
    print("Test indicators cleared.")
