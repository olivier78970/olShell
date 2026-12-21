#!/usr/bin/env python3
"""Lists, sets and previews SDDM's login screen theme, for the settings' Login screen.

Usage:
  sddm-theme.py list
  sddm-theme.py check
  sddm-theme.py apply THEME      (as root, through pkexec)
  sddm-theme.py preview THEME
  sddm-theme.py hold-binds
  sddm-theme.py release-binds

SDDM reads its configuration from /usr/lib/sddm/sddm.conf.d/*.conf, then
/etc/sddm.conf.d/*.conf, then /etc/sddm.conf, a later value replacing an
earlier one. The theme is [Theme] Current, a folder of [Theme] ThemeDir
(/usr/share/sddm/themes by default); empty means SDDM's built-in theme.

`list` prints {"current", "themeDir", "themes": [{"id", "name", "qt",
"screenshot"}]} as JSON: the theme in effect, and the themes installed
(folders of ThemeDir holding a metadata.desktop), sorted by name. "qt" is the
Qt version the theme needs (its QtVersion, 5 when it has none), "screenshot"
the path of its picture (its Screenshot), "" when it has none.

`check` tells, for each theme installed (all of them at once, in parallel),
whether it would show at login, and what its QML logs, printing {THEME:
{"problem", "errors", "warnings"}} as JSON. "problem" is null when it would
show, else why not: "no-main" (its main QML file, its MainScript or
Main.qml, is missing), "no-greeter" (the greeter for its Qt version isn't
installed), "fallback" (the greeter, loading it without a window with
QT_QPA_PLATFORM=offscreen, falls back to SDDM's embedded theme) or "crashed"
(the greeter stops). "errors" and "warnings" are the greeter's messages, its
log going to the user's journal: errors are those that break a part of the
theme (a module not installed, a ReferenceError, a value it can't assign...),
the rest warnings, each without the theme folder's path. An error doesn't
make it a problem by itself: SDDM shows the theme anyway, without that part
(a virtual keyboard whose module isn't installed, say). When the journal holds
nothing of a greeter's, only the files are checked.

`apply` sets [Theme] Current to THEME (one of the installed themes, or "" for
the built-in one) in /etc/sddm.conf, the file read last, keeping its other
lines, after copying it once to /etc/sddm.conf.olshell.bak. It must run as
root, and refuses a theme failing `check`'s file checks (the shell only
offers to apply a theme `check` found no problem with: loading it needs the
user's journal, which root doesn't read the same way).

`hold-binds` takes Hyprland's window drag and resize mouse binds away (those
of the default submap whose dispatcher is drag or resize, whatever their
keys), while the shell's preview is open: the greeter is fullscreen, and
nothing else stops one moving it. It saves them first in
$XDG_RUNTIME_DIR/olshell-preview-binds.json (kept as it is when it exists
already, the binds being away then). `release-binds` binds again those saved
that are missing (a config reload may have put them back) and removes the
file; it does nothing without one, so the shell runs it at startup too, in
case one stopped with the preview open.

`preview` opens THEME in SDDM's greeter in test mode, a window of the current
session: sddm-greeter-qt6 for a Qt 6 theme, sddm-greeter for a Qt 5 one.
"""

import glob
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

MAIN_CONF = "/etc/sddm.conf"
BACKUP = "/etc/sddm.conf.olshell.bak"
CONF_FILES = (
    sorted(glob.glob("/usr/lib/sddm/sddm.conf.d/*.conf"))
    + sorted(glob.glob("/etc/sddm.conf.d/*.conf"))
    + [MAIN_CONF]
)
DEFAULT_THEME_DIR = "/usr/share/sddm/themes"


def read_ini(path):
    """Returns {section: {key: value}} of an ini file, {} when unreadable."""
    sections = {}
    section = None
    try:
        with open(path, encoding="utf-8", errors="replace") as file:
            for line in file:
                line = line.strip()
                if not line or line.startswith(("#", ";")):
                    continue
                if line.startswith("[") and line.endswith("]"):
                    section = sections.setdefault(line[1:-1].strip(), {})
                elif "=" in line and section is not None:
                    key, value = line.split("=", 1)
                    section[key.strip()] = value.strip()
    except OSError:
        pass
    return sections


def theme_settings():
    """The [Theme] Current and ThemeDir in effect, after every file."""
    current, theme_dir = "", DEFAULT_THEME_DIR
    for path in CONF_FILES:
        theme = read_ini(path).get("Theme", {})
        current = theme.get("Current", current)
        theme_dir = theme.get("ThemeDir", theme_dir) or DEFAULT_THEME_DIR
    return current, theme_dir


def themes(theme_dir):
    """The installed themes, sorted by name."""
    found = []
    for path in glob.glob(os.path.join(theme_dir, "*", "metadata.desktop")):
        folder = os.path.basename(os.path.dirname(path))
        meta = read_ini(path).get("SddmGreeterTheme", {})
        qt = meta.get("QtVersion", "5").strip()
        screenshot = os.path.join(os.path.dirname(path), meta.get("Screenshot", "")) if meta.get("Screenshot") else ""
        found.append({
            "id": folder,
            "name": meta.get("Name") or folder,
            "main": meta.get("MainScript") or "Main.qml",
            "qt": 6 if qt.startswith("6") else 5,
            "screenshot": screenshot if os.path.isfile(screenshot) else "",
        })
    return sorted(found, key=lambda theme: theme["name"].lower())


def greeter_for(theme):
    """The greeter binary a theme needs, or None when it isn't installed."""
    return shutil.which("sddm-greeter-qt6" if theme["qt"] == 6 else "sddm-greeter")


def file_problem(theme_dir, theme):
    """Why theme can't show at login from its files alone, or None."""
    if theme is None:
        return "missing"
    if not os.path.isfile(os.path.join(theme_dir, theme["id"], theme["main"])):
        return "no-main"
    if greeter_for(theme) is None:
        return "no-greeter"
    return None


# What in a greeter's message makes it an error rather than a warning.
ERROR_MARKS = (
    "is not installed", "Error:", "Unable to assign", "Cannot ", "is not a type",
    "not defined", "Fallback to embedded theme", "Type ", "unavailable",
)
# Messages of the check itself rather than of the theme: no SDDM daemon to
# talk to in test mode, and the greeter being stopped.
NOISE = ("Socket error:", "Signal received:")


def journal_of(pid):
    """The greeter's messages in the user's journal: [(priority, text)]."""
    result = subprocess.run(
        ["journalctl", "--user", f"_PID={pid}", "-o", "json", "--no-pager"],
        capture_output=True, text=True, check=False,
    )
    messages = []
    for line in result.stdout.splitlines():
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        text = entry.get("MESSAGE")
        if isinstance(text, str):
            messages.append((int(entry.get("PRIORITY", 6)), text))
    return messages


def start_load(theme_dir, theme):
    """Starts the greeter on theme, without a window."""
    return subprocess.Popen(
        [greeter_for(theme), "--test-mode", "--theme", os.path.join(theme_dir, theme["id"])],
        env=dict(os.environ, QT_QPA_PLATFORM="offscreen"),
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )


def loaded(messages):
    """Whether the greeter has made its view (the theme, or its fallback)."""
    return any("Adding view" in text or "Fallback to embedded theme" in text for _, text in messages)


def stop(greeter):
    if greeter.poll() is None:
        greeter.terminate()
        try:
            greeter.wait(timeout=3)
        except subprocess.TimeoutExpired:
            greeter.kill()


def report(theme_dir, theme, greeter, stopped):
    """The check's answer for a theme whose greeter has run (see `check`)."""
    folder = "file://" + os.path.join(theme_dir, theme["id"]) + "/"
    errors, warnings = [], []
    messages = journal_of(greeter.pid)
    for priority, text in messages:
        # Information, and SDDM's own lines, aren't the theme's.
        if priority > 4 or text.startswith(NOISE):
            continue
        # A QML error repeats its source line under it: the first line says it.
        text = text.splitlines()[0].strip().replace(folder, "")
        found = errors if any(mark in text for mark in ERROR_MARKS) else warnings
        if text not in found:
            found.append(text)
    problem = None
    if any("Fallback to embedded theme" in text for _, text in messages):
        problem = "fallback"
    elif stopped and greeter.returncode != 0:
        problem = "crashed"
    return {"problem": problem, "errors": errors, "warnings": warnings}


def check():
    _, theme_dir = theme_settings()
    answers, running = {}, {}
    for theme in themes(theme_dir):
        problem = file_problem(theme_dir, theme)
        if problem:
            answers[theme["id"]] = {"problem": problem, "errors": [], "warnings": []}
        else:
            running[theme["id"]] = (theme, start_load(theme_dir, theme))
    # Until each has made its view, or stopped, within 6 seconds.
    deadline = time.monotonic() + 6
    waiting = dict(running)
    while waiting and time.monotonic() < deadline:
        time.sleep(0.3)
        for theme_id, (theme, greeter) in list(waiting.items()):
            if greeter.poll() is not None or loaded(journal_of(greeter.pid)):
                del waiting[theme_id]
    stopped = {theme_id: greeter.poll() is not None for theme_id, (_, greeter) in running.items()}
    for _, greeter in running.values():
        stop(greeter)
    # (The journal takes a moment to hold the last messages.)
    time.sleep(0.3)
    for theme_id, (theme, greeter) in running.items():
        answers[theme_id] = report(theme_dir, theme, greeter, stopped[theme_id])
    print(json.dumps(answers))


def list_themes():
    current, theme_dir = theme_settings()
    print(json.dumps({"current": current, "themeDir": theme_dir, "themes": themes(theme_dir)}))


def set_current(text, theme):
    """Text of an sddm.conf with [Theme] Current set to theme."""
    lines = text.splitlines(keepends=True)
    if lines and not lines[-1].endswith("\n"):
        lines[-1] += "\n"
    section = None
    theme_start = None
    for index, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            section = stripped[1:-1].strip()
            if section == "Theme" and theme_start is None:
                theme_start = index
        elif section == "Theme" and re.match(r"\s*Current\s*=", line):
            lines[index] = f"Current={theme}\n"
            return "".join(lines)
    if theme_start is not None:
        lines.insert(theme_start + 1, f"Current={theme}\n")
    else:
        if lines and lines[-1].strip():
            lines.append("\n")
        lines += ["[Theme]\n", f"Current={theme}\n"]
    return "".join(lines)


def apply(theme):
    if os.geteuid() != 0:
        sys.exit("apply must run as root")
    _, theme_dir = theme_settings()
    if theme != "":
        problem = file_problem(theme_dir, next((found for found in themes(theme_dir) if found["id"] == theme), None))
        if problem:
            sys.exit(f"theme {theme!r} can't show at login: {problem}")
    try:
        with open(MAIN_CONF, encoding="utf-8") as file:
            text = file.read()
    except FileNotFoundError:
        text = ""
    updated = set_current(text, theme)
    if updated == text:
        return
    if text and not os.path.exists(BACKUP):
        shutil.copy2(MAIN_CONF, BACKUP)
    # Written beside it then renamed, so SDDM never reads half a file.
    handle, temporary = tempfile.mkstemp(dir="/etc", prefix=".sddm.conf.")
    with os.fdopen(handle, "w", encoding="utf-8") as file:
        file.write(updated)
    os.chmod(temporary, 0o644)
    os.replace(temporary, MAIN_CONF)


def preview(theme):
    _, theme_dir = theme_settings()
    found = next((candidate for candidate in themes(theme_dir) if candidate["id"] == theme), None)
    if found is None:
        sys.exit(f"no theme {theme!r} in {theme_dir}")
    greeter = greeter_for(found)
    if greeter is None:
        sys.exit(f"no SDDM greeter for Qt {found['qt']}")
    os.execv(greeter, [greeter, "--test-mode", "--theme", os.path.join(theme_dir, theme)])


HELD_BINDS = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "olshell-preview-binds.json")
# Hyprland's modifier bits, as its bind strings name them.
MODIFIERS = ((64, "SUPER"), (4, "CTRL"), (8, "ALT"), (1, "SHIFT"), (2, "CAPS"), (16, "MOD2"), (32, "MOD3"), (128, "MOD5"))
# The window dispatchers held, by their name in `hyprctl binds`, with the Lua making them.
HELD_DISPATCHERS = {"HL.Dispatcher(drag)": "hl.dsp.window.drag()", "HL.Dispatcher(resize)": "hl.dsp.window.resize()"}


def hypr_binds():
    result = subprocess.run(["hyprctl", "binds", "-j"], capture_output=True, text=True, check=False)
    try:
        return json.loads(result.stdout)
    except ValueError:
        return []


def bind_name(bind):
    """A bind's keys as hl.bind() takes them, e.g. "SUPER + mouse:272"."""
    mods = [name for bit, name in MODIFIERS if bind["modmask"] & bit]
    return " + ".join(mods + [bind["key"]])


def window_mouse_binds(binds):
    return [
        {"name": bind_name(bind), "dispatcher": bind["dispatcher"]}
        for bind in binds
        if bind.get("mouse") and bind.get("submap", "") == "" and bind["dispatcher"] in HELD_DISPATCHERS
    ]


def hypr_eval(lua):
    subprocess.run(["hyprctl", "eval", lua], capture_output=True, text=True, check=False)


def hold_binds():
    current = window_mouse_binds(hypr_binds())
    if not os.path.exists(HELD_BINDS):
        with open(HELD_BINDS, "w", encoding="utf-8") as file:
            json.dump(current, file)
    for bind in current:
        hypr_eval(f"hl.unbind({json.dumps(bind['name'])})")


def release_binds():
    try:
        with open(HELD_BINDS, encoding="utf-8") as file:
            held = json.load(file)
    except (OSError, ValueError):
        return
    present = {bind["name"] for bind in window_mouse_binds(hypr_binds())}
    for bind in held:
        if bind["name"] not in present and bind["dispatcher"] in HELD_DISPATCHERS:
            hypr_eval(f"hl.bind({json.dumps(bind['name'])}, {HELD_DISPATCHERS[bind['dispatcher']]}, {{ mouse = true }})")
    os.remove(HELD_BINDS)


def main():
    if sys.argv[1:] == ["list"]:
        list_themes()
    elif sys.argv[1:] == ["hold-binds"]:
        hold_binds()
    elif sys.argv[1:] == ["release-binds"]:
        release_binds()
    elif sys.argv[1:] == ["check"]:
        check()
    elif len(sys.argv) == 3 and sys.argv[1] == "apply":
        apply(sys.argv[2])
    elif len(sys.argv) == 3 and sys.argv[1] == "preview":
        preview(sys.argv[2])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
