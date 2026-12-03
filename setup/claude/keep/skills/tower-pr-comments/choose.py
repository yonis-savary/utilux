#!/usr/bin/env python3
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

NAME = "org.freedesktop.Notifications"
PATH = "/org/freedesktop/Notifications"
CRITICAL = 2


def choose(summary, body, actions):
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    loop = GLib.MainLoop()
    state = {"id": None, "choice": ""}

    def on_signal(_connection, _sender, _path, _interface, signal, parameters):
        values = parameters.unpack()
        # Notification spec 1.2 sends ActivationToken for the same notification just before ActionInvoked
        if values[0] != state["id"] or signal not in ("ActionInvoked", "NotificationClosed"):
            return
        if signal == "ActionInvoked":
            state["choice"] = values[1]
        loop.quit()

    bus.signal_subscribe(NAME, NAME, None, PATH, None, Gio.DBusSignalFlags.NONE, on_signal)
    # Plasma closes a notification with actions as soon as its sender leaves the bus: this process waits on the same connection
    reply = bus.call_sync(
        NAME, PATH, NAME, "Notify",
        GLib.Variant("(susssasa{sv}i)", ("Tower", 0, "", summary, body, actions, {"urgency": GLib.Variant("y", CRITICAL)}, 0)),
        GLib.VariantType("(u)"), Gio.DBusCallFlags.NONE, -1, None,
    )
    state["id"] = reply.unpack()[0]
    loop.run()
    return state["choice"]


if __name__ == "__main__":
    summary, body, *actions = sys.argv[1:]
    print(choose(summary, body, actions))
