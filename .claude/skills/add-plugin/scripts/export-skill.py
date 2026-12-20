#!/usr/bin/env python3
"""Exports the olshell-plugin skill into a plugin's repository, so that Claude
started there knows how to write, check and test an olShell plugin.

The skill is generated, never edited by hand: its SKILL.md is
export/SKILL.md.in with the add-plugin skill's rules and testing sections
filled in, its reference/plugins.md is docs/plugins.md, and its examples/ are
bundled plugins whose QML files get a `.txt` suffix (inside a linked plugin,
Quickshell and the checks would otherwise take them for the plugin's own).
Running it again replaces the copy, after the shell changes.

Usage (from anywhere):
  export-skill.py <plugin dir>        write <plugin dir>/.claude/skills/olshell-plugin/
  export-skill.py --out <skill dir>   write the skill folder itself there
"""
import datetime
import re
import shutil
import subprocess
import sys
from pathlib import Path

SKILL = Path(__file__).resolve().parent.parent
SHELL = Path(subprocess.check_output(["git", "-C", str(SKILL), "rev-parse", "--show-toplevel"], text=True).strip())
NAME = "olshell-plugin"
# The bundled plugins copied as examples (SKILL.md.in says what each shows).
EXAMPLES = ("emoji", "printer", "weather", "worldClocks")
# Data files too big to copy whole: only their first lines go.
TRUNCATED = {"emoji.tsv": 40}
# The file marking a folder as an export, which a new export may replace.
MARKER = ".exported-from-olshell"
# Bullets of the add-plugin skill that only make sense inside olShell.
SHELL_ONLY = ("- **Moving a built-in feature",)
# Folders at the root of the checkout, whose paths become $OLSHELL/... once exported.
ROOTS = ("scripts", "config", "components", "modules", "services", "docs", "plugins", ".claude")


def git(*args):
    result = subprocess.run(["git", "-C", str(SHELL), *args], capture_output=True, text=True)
    return result.stdout.strip()


def portable(text, depth):
    """Rewrites a document of the checkout (`depth` folders below its root) for
    the plugin's repository: links to the examples point into the skill,
    other links and root-relative paths point into $OLSHELL, and the shell's
    skills are named with their path."""
    up = r"(?:\.\./){%d}" % depth

    def link(match):
        label, target = match.group(1), match.group(2)
        example = re.fullmatch(r"plugins/(\w+)(/.*)?", target)
        if example and example.group(1) in EXAMPLES:
            return f"[{label}](examples/{example.group(1)}{example.group(2) or ''})"
        if target == "docs/plugins.md":
            return f"[{label}](reference/plugins.md)"
        return f"{label} (`$OLSHELL/{target}`)"

    text = re.sub(r"\[([^\]]+)\]\(" + up + r"([^)#]+)(?:#[^)]*)?\)", link, text)
    # Links between docs/ files, from docs/plugins.md itself.
    text = re.sub(r"\[([^\]]+)\]\(([\w-]+\.md)\)", r"\1 (`$OLSHELL/docs/\2`)", text)
    text = re.sub(r"`((?:%s)/[^`]*)`" % "|".join(map(re.escape, ROOTS)), r"`$OLSHELL/\1`", text)
    text = re.sub(r"the `([\w-]+)` skill", r"the `\1` skill (`$OLSHELL/.claude/skills/\1/SKILL.md`)", text)
    text = re.sub(r"\(`([\w-]+)` skill\)", r"(the `\1` skill, `$OLSHELL/.claude/skills/\1/SKILL.md`)", text)
    text = re.sub(r"(?<![/`$\w])docs/plugins\.md", "`$OLSHELL/docs/plugins.md`", text)
    # shell.sh finds its checkout from its own path, so it runs from the plugin's repository.
    text = re.sub(r"^S=\.claude/", 'S="$OLSHELL"/.claude/', text, flags=re.M)
    return text


def section(markdown, title):
    """The `## title` section of `markdown`, heading included, without the
    bullets that only make sense inside olShell."""
    match = re.search(r"^## " + re.escape(title) + r"\n.*?(?=^## |\Z)", markdown, re.S | re.M)
    if not match:
        sys.exit(f"add-plugin/SKILL.md has no '## {title}' section")
    lines, skipping = [], False
    for line in match.group(0).rstrip().splitlines():
        if line.startswith("- "):
            skipping = line.startswith(SHELL_ONLY)
        if not skipping:
            lines.append(line)
    return "\n".join(lines)


def build(out):
    template = (SKILL / "export" / "SKILL.md.in").read_text()
    rules = (SKILL / "SKILL.md").read_text()
    api = re.search(r"apiVersion: (\d+)", (SHELL / "config" / "Plugins.qml").read_text()).group(1)
    commit = git("log", "-1", "--format=%h")
    if git("status", "--porcelain"):
        commit += " (with uncommitted changes)"
    remote = git("remote", "get-url", "origin")
    values = {
        "COMMIT": commit,
        "CHECKOUT": str(SHELL).replace(str(Path.home()), "~", 1),
        "DATE": datetime.date.today().isoformat(),
        "API_VERSION": api,
        "REMOTE": f"`{remote}`" if remote else "olShell's repository (ask the user for its address)",
    }
    text = re.sub(r"\{\{SECTION:([^}]+)\}\}", lambda m: portable(section(rules, m.group(1)), 3), template)
    text = re.sub(r"\{\{(\w+)\}\}", lambda m: values[m.group(1)], text)
    left = re.findall(r"\{\{[^}]*\}\}", text)
    if left:
        sys.exit(f"SKILL.md.in: unknown placeholders {left}")

    if out.exists():
        if not (out / MARKER).is_file():
            sys.exit(f"{out} exists and isn't an export of this skill: remove it first")
        shutil.rmtree(out)
    (out / "reference").mkdir(parents=True)
    (out / "SKILL.md").write_text(text)
    reference = (SHELL / "docs" / "plugins.md").read_text()
    note = (
        f"> Exported from olShell's `docs/plugins.md` ({commit}). \"This repository\" below is olShell, and its "
        "paths and commands are relative to the olShell checkout (`$OLSHELL`): run the commands from there, "
        "except paths starting with `examples/`, which are in this skill's folder.\n\n"
    )
    (out / "reference" / "plugins.md").write_text(note + portable(reference, 1))
    for plugin in EXAMPLES:
        source, target = SHELL / "plugins" / plugin, out / "examples" / plugin
        target.mkdir(parents=True)
        for path in sorted(source.iterdir()):
            if not path.is_file():
                continue
            name = path.name + ".txt" if path.suffix == ".qml" else path.name
            if path.name in TRUNCATED:
                lines = path.read_text().splitlines(keepends=True)[: TRUNCATED[path.name]]
                (target / name).write_text("".join(lines))
            else:
                shutil.copy2(path, target / name)
    (out / MARKER).write_text(f"olShell {commit}, plugin interface {api}\n")
    print(f"exported {NAME} (olShell {commit}, plugin interface {api}) to {out}")


def main():
    args = sys.argv[1:]
    if len(args) == 2 and args[0] == "--out":
        out = Path(args[1]).expanduser().resolve()
    elif len(args) == 1 and not args[0].startswith("-"):
        plugin = Path(args[0]).expanduser().resolve()
        if not plugin.is_dir():
            sys.exit(f"{plugin} isn't a folder")
        out = plugin / ".claude" / "skills" / NAME
    else:
        sys.exit("Usage" + __doc__.split("Usage", 1)[1])
    build(out)


main()
