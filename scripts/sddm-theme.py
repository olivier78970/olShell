#!/usr/bin/env python3
"""Lists, checks, previews, installs and sets SDDM's login screen theme, for the settings' Login screen.

Usage:
  sddm-theme.py list
  sddm-theme.py check
  sddm-theme.py preview THEME
  sddm-theme.py apply THEME [SOURCE OWNER]   (as root, through pkexec)
  sddm-theme.py remove THEME SOURCE OWNER    (as root, through pkexec)
  sddm-theme.py remove-user THEME
  sddm-theme.py sync-olshell WALLPAPER [KEY=VALUE]...

SDDM reads its configuration from /usr/lib/sddm/sddm.conf.d/*.conf, then
/etc/sddm.conf.d/*.conf, then /etc/sddm.conf, a later value replacing an
earlier one. The theme is [Theme] Current, a folder of [Theme] ThemeDir
(/usr/share/sddm/themes by default); empty means SDDM's built-in theme.

Besides the system's themes (folders of ThemeDir holding a metadata.desktop),
the user keeps themes of their own in $XDG_DATA_HOME/olShell/sddm-themes
(~/.local/share/olShell/sddm-themes), the olShell theme among them (the lock
screen as a login screen). SDDM can't read the user's home folder at login,
so one of them is copied into ThemeDir to be used (`apply` with SOURCE); it
can be checked and previewed from where it is. A user theme with the id of a
system one stands for it.

`list` prints {"current", "themeDir", "themes": [{"id", "name", "qt",
"screenshot", "dir", "user", "installed", "upToDate", "packaged"}]} as JSON: the theme in
effect, and the themes, sorted by name. "qt" is the Qt version the theme
needs (its QtVersion, 5 when it has none), "screenshot" the path of its
picture (its Screenshot), "" when it has none, "dir" its folder. "user"
tells a user theme,
"installed" whether it is in ThemeDir (a system theme always is), and
"upToDate" whether that copy has the user's files (data/ aside), and
"packaged" whether a package owns its copy in ThemeDir (pacman's; such a
theme is the package's to remove).

`check` tells, for each theme (all of them at once, in parallel, a user
theme from the user's folder), whether it would show at login, and what its
QML logs, printing {THEME: {"problem", "errors", "warnings"}} as JSON.
"problem" is null when it would show, else why not: "no-main" (its main QML
file, its MainScript or Main.qml, is missing), "no-greeter" (the greeter for
its Qt version isn't installed), "fallback" (the greeter, loading it without
a window with QT_QPA_PLATFORM=offscreen, falls back to SDDM's embedded theme)
or "crashed" (the greeter stops). "errors" and "warnings" are the greeter's
messages, its log going to the user's journal: errors are those that break a
part of the theme (a module not installed, a ReferenceError, a value it can't
assign...), the rest warnings, each without the theme folder's path. An error
doesn't make it a problem by itself: SDDM shows the theme anyway, without
that part (a virtual keyboard whose module isn't installed, say). When the
journal holds nothing of a greeter's, only the files are checked.

`preview` opens THEME in SDDM's greeter in test mode, a window of the current
session: sddm-greeter-qt6 for a Qt 6 theme, sddm-greeter for a Qt 5 one.

`apply` sets [Theme] Current to THEME (or "" for the built-in one) in
/etc/sddm.conf, the file read last, keeping its other lines, after copying it
once to /etc/sddm.conf.olshell.bak. It must run as root. With SOURCE (a user
theme's folder, named THEME) and OWNER (the user's name), it first copies
that theme into ThemeDir/THEME, its files root's but for its data/ folder,
OWNER's, so the shell can keep what the theme shows up to date without a
password (`sync-olshell`). It refuses a theme failing `check`'s file checks
(the shell only offers to apply a theme `check` found no problem with:
loading it needs the user's journal, which root doesn't read the same way).

`remove` deletes user theme THEME's copy in ThemeDir, as root: SOURCE, its
folder (in OWNER's olShell/sddm-themes, named THEME), tells it is one of the
user's (the system's own themes aren't removed here). It refuses the theme in
use, and a copy a package owns, and succeeds without a copy (a theme never
applied). `remove-user` then deletes the user's folder of THEME, as the user:
the shell runs it once `remove` has worked, the password having confirmed
the removal.

`sync-olshell` writes what the olShell theme shows into its data/ folder, in
the user's folder and in ThemeDir when it is installed there: it copies
WALLPAPER (a file, "" for none) to data/wallpaper when it changed, and writes
each KEY=VALUE to data/theme.conf (the theme's ConfigFile, read through
SDDM's `config`), quoted, so a comma doesn't make a list of it.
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


USER_THEMES = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share"), "olShell", "sddm-themes")
OLSHELL = "olshell"
THEME_ID = re.compile(r"[A-Za-z0-9._-]+")


def themes_in(folder):
    """The themes of a folder: {id: theme}."""
    found = {}
    for path in glob.glob(os.path.join(folder, "*", "metadata.desktop")):
        theme_dir = os.path.dirname(path)
        folder_name = os.path.basename(theme_dir)
        if not THEME_ID.fullmatch(folder_name):
            continue
        meta = read_ini(path).get("SddmGreeterTheme", {})
        qt = meta.get("QtVersion", "5").strip()
        screenshot = os.path.join(theme_dir, meta.get("Screenshot", "")) if meta.get("Screenshot") else ""
        found[folder_name] = {
            "id": folder_name,
            "name": meta.get("Name") or folder_name,
            "main": meta.get("MainScript") or "Main.qml",
            "qt": 6 if qt.startswith("6") else 5,
            "screenshot": screenshot if os.path.isfile(screenshot) else "",
            "dir": theme_dir,
            "user": False,
            "installed": True,
            "upToDate": True,
        }
    return found


def theme_files(folder):
    """A theme's files but its data/ folder's ({path in it: bytes}), links left out."""
    files = {}
    for root_dir, dirs, names in os.walk(folder):
        dirs[:] = [name for name in dirs if not os.path.islink(os.path.join(root_dir, name))
                   and not (root_dir == folder and name == "data")]
        for name in names:
            path = os.path.join(root_dir, name)
            if os.path.islink(path) or not os.path.isfile(path):
                continue
            with open(path, "rb") as file:
                files[os.path.relpath(path, folder)] = file.read()
    return files


def same_files(source, target):
    """Whether target has source's files (data/ aside), each the same."""
    for relative, content in theme_files(source).items():
        try:
            with open(os.path.join(target, relative), "rb") as file:
                if file.read() != content:
                    return False
        except OSError:
            return False
    return True


def themes(theme_dir):
    """The system's themes and the user's, a user theme standing for a system
    one of its id, sorted by name."""
    found = themes_in(theme_dir)
    for theme_id, theme in themes_in(USER_THEMES).items():
        installed = os.path.join(theme_dir, theme_id)
        theme["user"] = True
        theme["installed"] = os.path.isfile(os.path.join(installed, "metadata.desktop"))
        theme["upToDate"] = theme["installed"] and same_files(theme["dir"], installed)
        found[theme_id] = theme
    return sorted(found.values(), key=lambda theme: theme["name"].lower())


def greeter_for(theme):
    """The greeter binary a theme needs, or None when it isn't installed."""
    return shutil.which("sddm-greeter-qt6" if theme["qt"] == 6 else "sddm-greeter")


def file_problem(theme):
    """Why theme can't show at login from its files alone, or None."""
    if theme is None:
        return "missing"
    if not os.path.isfile(os.path.join(theme["dir"], theme["main"])):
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


def start_load(theme):
    """Starts the greeter on theme, without a window."""
    return subprocess.Popen(
        [greeter_for(theme), "--test-mode", "--theme", theme["dir"]],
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


def report(theme, greeter, stopped):
    """The check's answer for a theme whose greeter has run (see `check`)."""
    folder = "file://" + theme["dir"] + "/"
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
        problem = file_problem(theme)
        if problem:
            answers[theme["id"]] = {"problem": problem, "errors": [], "warnings": []}
        else:
            running[theme["id"]] = (theme, start_load(theme))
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
        answers[theme_id] = report(theme, greeter, stopped[theme_id])
    print(json.dumps(answers))


def packaged(paths):
    """Those of `paths` (folders) a package owns, by pacman (none without it)."""
    if not paths or shutil.which("pacman") is None:
        return set()
    result = subprocess.run(["pacman", "-Qo", *paths], capture_output=True, text=True, check=False,
                            env=dict(os.environ, LC_ALL="C"))
    # Its lines, in English whatever the user's language: "<path> is owned by <package> <version>".
    return {path for path in paths for line in result.stdout.splitlines()
            if line.startswith(path.rstrip("/") + "/ is owned by") or line.startswith(path.rstrip("/") + " is owned by")}


def list_themes():
    current, theme_dir = theme_settings()
    found = themes(theme_dir)
    installed = [os.path.join(theme_dir, theme["id"]) for theme in found if theme["installed"]]
    owned = packaged(installed)
    for theme in found:
        theme["packaged"] = os.path.join(theme_dir, theme["id"]) in owned
    listed = [{key: theme[key] for key in ("id", "name", "qt", "screenshot", "dir", "user", "installed", "upToDate", "packaged")}
              for theme in found]
    print(json.dumps({"current": current, "themeDir": theme_dir, "themes": listed}))


def install(source, theme_id, owner, theme_dir):
    """Copies user theme `source` into ThemeDir/theme_id (see `apply`)."""
    import pwd
    try:
        account = pwd.getpwnam(owner)
    except KeyError:
        sys.exit(f"no user {owner!r}")
    source = os.path.realpath(source)
    if not THEME_ID.fullmatch(theme_id) or os.path.basename(source) != theme_id:
        sys.exit(f"{source} isn't the theme {theme_id!r}")
    if not os.path.isfile(os.path.join(source, "metadata.desktop")):
        sys.exit(f"{source} holds no theme")
    target = os.path.join(theme_dir, theme_id)
    if os.path.islink(target):
        sys.exit(f"{target} is a link")
    os.makedirs(target, mode=0o755, exist_ok=True)
    for relative, content in theme_files(source).items():
        path = os.path.join(target, relative)
        os.makedirs(os.path.dirname(path), mode=0o755, exist_ok=True)
        write_atomic(path, content)
    # Its data/ folder, the user's, with the files it has in the user's copy.
    if os.path.isdir(os.path.join(source, "data")):
        data = os.path.join(target, "data")
        if os.path.islink(data):
            os.remove(data)
        os.makedirs(data, mode=0o755, exist_ok=True)
        os.chown(data, account.pw_uid, account.pw_gid)
        os.chmod(data, 0o755)
        for name in os.listdir(os.path.join(source, "data")):
            path = os.path.join(source, "data", name)
            if os.path.islink(path) or not os.path.isfile(path):
                continue
            with open(path, "rb") as file:
                write_atomic(os.path.join(data, name), file.read())
            os.chown(os.path.join(data, name), account.pw_uid, account.pw_gid)


def ini_quoted(value):
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_atomic(path, content):
    handle, temporary = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".olshell.")
    with os.fdopen(handle, "wb") as file:
        file.write(content)
    os.chmod(temporary, 0o644)
    os.replace(temporary, path)


def sync_data(data, wallpaper, content):
    """Writes the olShell theme's data into folder `data` (see `sync-olshell`)."""
    target = os.path.join(data, "theme.conf")
    try:
        with open(target, encoding="utf-8") as file:
            same = file.read() == content
    except OSError:
        same = False
    if not same:
        write_atomic(target, content.encode("utf-8"))
    # The wallpaper, copied only when it is another file or has changed.
    picture = os.path.join(data, "wallpaper")
    stamp_path = os.path.join(data, "wallpaper.source")
    if wallpaper and os.path.isfile(wallpaper):
        info = os.stat(wallpaper)
        stamp = f"{wallpaper}|{info.st_size}|{int(info.st_mtime)}"
        try:
            with open(stamp_path, encoding="utf-8") as file:
                same = file.read() == stamp and os.path.isfile(picture)
        except OSError:
            same = False
        if not same:
            with open(wallpaper, "rb") as file:
                write_atomic(picture, file.read())
            write_atomic(stamp_path, stamp.encode("utf-8"))
    elif not wallpaper:
        for path in (picture, stamp_path):
            if os.path.exists(path):
                os.remove(path)


def sync_olshell(wallpaper, pairs):
    _, theme_dir = theme_settings()
    settings = {}
    for pair in pairs:
        key, _, value = pair.partition("=")
        if re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", key):
            settings[key] = value.replace("\n", " ")
    content = "[General]\n" + "".join(f"{key}={ini_quoted(settings[key])}\n" for key in sorted(settings))
    user_theme = os.path.join(USER_THEMES, OLSHELL)
    if not os.path.isfile(os.path.join(user_theme, "metadata.desktop")):
        sys.exit(f"no olShell theme in {USER_THEMES}")
    folders = [os.path.join(user_theme, "data")]
    os.makedirs(folders[0], exist_ok=True)
    installed = os.path.join(theme_dir, OLSHELL, "data")
    if os.path.isdir(installed) and os.access(installed, os.W_OK):
        folders.append(installed)
    for data in folders:
        sync_data(data, wallpaper, content)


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


def apply(theme, source=None, owner=None):
    if os.geteuid() != 0:
        sys.exit("apply must run as root")
    _, theme_dir = theme_settings()
    if source is not None:
        install(source, theme, owner, theme_dir)
    if theme != "":
        problem = file_problem(themes_in(theme_dir).get(theme))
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


def remove(theme, source, owner):
    import pwd
    if os.geteuid() != 0:
        sys.exit("remove must run as root")
    current, theme_dir = theme_settings()
    if not THEME_ID.fullmatch(theme) or theme in (".", ".."):
        sys.exit(f"no theme {theme!r}")
    if theme == current:
        sys.exit(f"{theme!r} is the theme in use")
    try:
        account = pwd.getpwnam(owner)
    except KeyError:
        sys.exit(f"no user {owner!r}")
    # The user's folder: a theme of theirs, named THEME, in an olShell/sddm-themes
    # folder of their home, theirs.
    source = os.path.abspath(source)
    parent = os.path.dirname(source)
    if (os.path.islink(source) or os.path.basename(source) != theme
            or os.path.basename(parent) != "sddm-themes" or os.path.basename(os.path.dirname(parent)) != "olShell"
            or not os.path.realpath(source).startswith(os.path.realpath(account.pw_dir) + os.sep)
            or os.stat(source).st_uid != account.pw_uid
            or not os.path.isfile(os.path.join(source, "metadata.desktop"))):
        sys.exit(f"{source} isn't {owner}'s theme {theme!r}")
    # (No copy, a theme never applied: nothing to delete, and it succeeds, the
    # password having confirmed the removal of the user's folder.)
    target = os.path.join(theme_dir, theme)
    if os.path.islink(target):
        sys.exit(f"{target} is a link")
    if not os.path.isfile(os.path.join(target, "metadata.desktop")):
        return
    if packaged([target]):
        sys.exit(f"{target} belongs to a package")
    shutil.rmtree(target)


def remove_user(theme):
    current, _ = theme_settings()
    folder = os.path.join(USER_THEMES, theme)
    if not THEME_ID.fullmatch(theme) or theme in (".", ".."):
        sys.exit(f"no theme {theme!r}")
    if theme == current:
        sys.exit(f"{theme!r} is the theme in use")
    if os.path.islink(folder) or not os.path.isfile(os.path.join(folder, "metadata.desktop")):
        sys.exit(f"no theme {theme!r} in {USER_THEMES}")
    shutil.rmtree(folder)


def preview(theme):
    _, theme_dir = theme_settings()
    found = next((candidate for candidate in themes(theme_dir) if candidate["id"] == theme), None)
    if found is None:
        sys.exit(f"no theme {theme!r}")
    greeter = greeter_for(found)
    if greeter is None:
        sys.exit(f"no SDDM greeter for Qt {found['qt']}")
    os.execv(greeter, [greeter, "--test-mode", "--theme", found["dir"]])


def main():
    if sys.argv[1:] == ["list"]:
        list_themes()
    elif sys.argv[1:] == ["check"]:
        check()
    elif len(sys.argv) == 3 and sys.argv[1] == "preview":
        preview(sys.argv[2])
    elif len(sys.argv) in (3, 5) and sys.argv[1] == "apply":
        apply(*sys.argv[2:])
    elif len(sys.argv) == 5 and sys.argv[1] == "remove":
        remove(*sys.argv[2:])
    elif len(sys.argv) == 3 and sys.argv[1] == "remove-user":
        remove_user(sys.argv[2])
    elif len(sys.argv) >= 3 and sys.argv[1] == "sync-olshell":
        sync_olshell(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
