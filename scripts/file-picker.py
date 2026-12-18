#!/usr/bin/env python3
"""Opens the system file picker and prints the file or folder chosen.

Usage:
  file-picker.py file|folder TITLE [CURRENT]

Asks the XDG desktop portal's FileChooser (the picker of the desktop the
portal is set up for, GTK's or KDE's), and when no portal answers, zenity.
The picker opens in the folder of CURRENT (a path, "~" for the home folder,
or a comma-separated list, whose last entry counts), else in the home folder.

Prints the path chosen, with the home folder written "~", and exits 0; exits 1
with nothing printed when the picker is closed without a choice, 2 when no
picker could be opened.
"""

import os
import secrets
import shutil
import subprocess
import sys
from urllib.parse import unquote, urlparse

HOME = os.path.expanduser("~")


def start_folder(current):
    """The existing folder CURRENT names or holds, else the home folder."""
    entry = (current or "").split(",")[-1].strip()
    path = os.path.expanduser(entry) if entry else HOME
    while path and not os.path.isdir(path):
        parent = os.path.dirname(path)
        if parent == path:
            return HOME
        path = parent
    return path or HOME


def tilde(path):
    """PATH with the home folder written "~"."""
    if path == HOME or path.startswith(HOME + "/"):
        return "~" + path[len(HOME):]
    return path


def portal(mode, title, folder):
    """The path picked through the portal, "" when none was, None when the
    portal can't be reached."""
    try:
        import gi
        gi.require_version("Gio", "2.0")
        gi.require_version("GLib", "2.0")
        from gi.repository import Gio, GLib
        bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    except Exception:
        return None
    token = "olshell" + secrets.token_hex(6)
    sender = bus.get_unique_name()[1:].replace(".", "_")
    handle = f"/org/freedesktop/portal/desktop/request/{sender}/{token}"
    loop = GLib.MainLoop()
    result = {}

    # The portal answers on the request object once the picker closes:
    # response 0 with the URIs chosen, anything else for a cancel.
    def on_response(_bus, _sender, _path, _interface, _signal, params):
        response, results = params.unpack()
        uris = results.get("uris", []) if response == 0 else []
        result["path"] = unquote(urlparse(uris[0]).path) if uris else ""
        loop.quit()

    bus.signal_subscribe("org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request", "Response",
                         handle, None, Gio.DBusSignalFlags.NO_MATCH_RULE, on_response)
    options = {
        "handle_token": GLib.Variant("s", token),
        "modal": GLib.Variant("b", True),
        "directory": GLib.Variant("b", mode == "folder"),
        "current_folder": GLib.Variant("ay", folder.encode() + b"\0"),
    }
    try:
        bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                      "org.freedesktop.portal.FileChooser", "OpenFile",
                      GLib.Variant("(ssa{sv})", ("", title, options)), None, Gio.DBusCallFlags.NONE, -1, None)
    except Exception:
        return None
    loop.run()
    return result.get("path", "")


def zenity(mode, title, folder):
    """The path picked through zenity, "" when none was, None without it."""
    if not shutil.which("zenity"):
        return None
    command = ["zenity", "--file-selection", "--title", title, "--filename", folder + "/"]
    if mode == "folder":
        command.append("--directory")
    done = subprocess.run(command, capture_output=True, text=True)
    return done.stdout.strip() if done.returncode == 0 else ""


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in ("file", "folder"):
        print(__doc__, file=sys.stderr)
        return 2
    mode, title = sys.argv[1], sys.argv[2]
    folder = start_folder(sys.argv[3] if len(sys.argv) > 3 else "")
    path = portal(mode, title, folder)
    if path is None:
        path = zenity(mode, title, folder)
    if path is None:
        print("no file picker: neither the desktop portal nor zenity answered", file=sys.stderr)
        return 2
    if not path:
        return 1
    print(tilde(path))
    return 0


if __name__ == "__main__":
    sys.exit(main())
