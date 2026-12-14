#!/usr/bin/env bash
# Runs, checks and deploys olShell: the checkout (this repo) for testing, the
# deployed copy (~/.config/olShell) for everyday use. Never both at once.
# Usage (from anywhere: the checkout is the repository holding this script):
#   shell.sh status                 which shell is running
#   shell.sh backup                 copy both shells' settings files aside
#   shell.sh dev [--stop-deployed]  back up, then run the checkout (stopping
#                                   the deployed shell only with the flag)
#   shell.sh restart                restart the checkout shell
#   shell.sh log [lines]            the checkout shell's log (default 60)
#   shell.sh errors                 only the errors logged since the last reload
#   shell.sh layers                 each monitor's layer surfaces (wallpaper, bar...)
#   shell.sh deploy                 copy master into the deployed copy
#   shell.sh deployed               stop the checkout, run the deployed copy
#   shell.sh ipc <target> <fn> [args]   an IPC call to the shell that is running
#                                   (the checkout's, else the deployed one's)
#   shell.sh plugin link <dir>      link an external plugin into both shells
#   shell.sh plugin unlink <id>     remove a linked plugin from both shells
#   shell.sh plugin list            the checkout's plugins and their problems
set -u

repo=$(git -C "$(dirname "$(readlink -f "$0")")" rev-parse --show-toplevel)
deployed="$HOME/.config/olShell"
backups="${XDG_CACHE_HOME:-$HOME/.cache}/olshell-backups"
# The shell exports QS_CONFIG_PATH (services/ConfigPath.qml), which clashes
# with --all and would point bare calls at the deployed copy.
qs() { env -u QS_CONFIG_PATH quickshell "$@"; }

# The pids of the shell of folder $1, from the process list: `qs list` can miss
# a shell for a moment while it reloads after files changed (a branch switch,
# a merge), so it isn't enough to know whether one is running. The pattern is
# anchored so it doesn't match a command line merely mentioning the path.
pids() { pgrep -f "^quickshell -p $1( |\$)"; }

running() { qs list --all 2>/dev/null | grep -F "Config path: $1/shell.qml" >/dev/null || [ -n "$(pids "$1")" ]; }

status() {
  running "$deployed" && echo "deployed shell: running ($deployed)" || echo "deployed shell: not running"
  running "$repo" && echo "checkout shell: running ($repo)" || echo "checkout shell: not running"
}

# Waits until no file of the shell of folder $1 has changed for 3 seconds
# (the shell's own config/*.json state and .git aside), at most 30 seconds.
# A change makes Quickshell reload, and a shell asked to quit while it is
# reloading (from about half a second to two seconds after the change) often
# crashes; Quickshell's crash handler then starts it again, next to the new
# one.
settle() {
  for _ in $(seq 60); do
    changed=$(find "$1" -path "$1/.git" -prune -o -path "$1/config/*.json" -prune \
      -o -type f -newermt "@$(( $(date +%s) - 3 ))" -print -quit 2>/dev/null)
    [ -z "$changed" ] && return 0
    sleep 0.5
  done
}

# Stops the shell of folder $1 (an absolute path: `quickshell kill -p .` does
# nothing) and waits until it is gone, so it has released its D-Bus names
# (notifications, polkit) before another shell starts and wants them. It
# lets a reload under way finish first (see settle()).
stop() {
  running "$1" || return 0
  settle "$1"
  qs kill -p "$1" >/dev/null 2>&1
  for _ in 1 2 3 4 5 6 7 8 9 10; do running "$1" || return 0; sleep 0.5; done
  # Still there (not in `qs list` to be killed that way): end its process.
  pids "$1" | xargs -r kill
  for _ in 1 2 3 4 5 6 7 8 9 10; do running "$1" || return 0; sleep 0.5; done
  echo "failed to stop $1"; return 1
}

backup() {
  local dir="$backups/$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$dir/checkout" "$dir/deployed"
  cp "$repo"/config/*.json "$dir/checkout/" 2>/dev/null
  cp "$deployed"/config/*.json "$dir/deployed/" 2>/dev/null
  echo "settings backed up to $dir"
}

# Starts the shell of folder $1 detached, then shows the start of its log.
start() {
  qs -p "$1" -d >/dev/null 2>&1
  for _ in 1 2 3 4 5 6 7 8 9 10; do running "$1" && break; sleep 0.5; done
  running "$1" || { echo "failed to start $1"; return 1; }
  sleep 2
  qs log -p "$1" -t 30 2>/dev/null
}

case ${1:-status} in
  status) status ;;
  backup) backup ;;
  dev)
    if running "$repo"; then echo "checkout shell already running"; status; exit 0; fi
    if running "$deployed"; then
      if [ "${2:-}" != "--stop-deployed" ]; then
        echo "The deployed shell is running. Ask the user before stopping it, then rerun with --stop-deployed."
        exit 2
      fi
      stop "$deployed" || exit 1
    fi
    backup
    start "$repo"
    ;;
  restart)
    stop "$repo" || exit 1
    backup
    start "$repo"
    ;;
  log) qs log -p "$repo" -t "${2:-60}" ;;
  errors)
    # The log from the last reload on (a reload restarts the QML), without
    # the Wayland text-input warnings that fill it. Nothing printed: clean.
    qs log -p "$repo" -t 2000 | awk '/Reloading configuration/{n=NR} {l[NR]=$0} END{for(i=n;i<=NR;i++)print l[i]}' \
      | grep -v textinput | grep -E 'ReferenceError|TypeError|Unable to assign|Cannot|ERROR' || true
    ;;
  layers)
    # How many layer surfaces each monitor has and their names, the
    # click-catching backdrops left out: the wallpaper daemon counts one, the
    # shell's bar another.
    hyprctl layers | awk '/^Monitor/{m=$2} /namespace:/{ if ($0 !~ /backdrop/) { n[m]++; match($0, /namespace: [^,]*/); ns[m]=ns[m] " " substr($0, RSTART + 11, RLENGTH - 11) } } END{for (m in n) print m " " n[m] " :" ns[m]}'
    ;;
  ipc)
    # Whichever shell runs, whatever QS_CONFIG_PATH says (and without a
    # shell-variable word-splitting trap, which `q="quickshell ipc call"` hits in zsh).
    shift
    if running "$repo"; then target="$repo"
    elif running "$deployed"; then target="$deployed"
    else echo "no shell is running"; exit 1; fi
    qs -p "$target" ipc call "$@"
    ;;
  deploy)
    branch=$(git -C "$repo" branch --show-current)
    [ "$branch" = master ] || echo "note: on branch $branch; deploying master, which doesn't have this branch's commits"
    git -C "$repo" diff --quiet master -- || echo "note: uncommitted changes aren't deployed (only master's commits are)"
    backup
    git -C "$repo" archive master | tar -x -C "$deployed"
    echo "deployed master ($(git -C "$repo" log -1 --format='%h %s' master | cut -c1-80))"
    # Files a deploy no longer copies (git archive only adds and replaces):
    # removed from master, or export-ignored in .gitattributes. The
    # git-ignored files the shell writes itself (the config/*.json state,
    # matugen/active.toml) are meant to stay, so they are left out.
    stale=$(cd "$deployed" && find . -type f ! -path './config/*.json' | sed 's|^\./||' | sort \
      | comm -23 - <(git -C "$repo" archive master | tar -t | grep -v '/$' | sort))
    ignored=$(printf '%s\n' "$stale" | git -C "$repo" check-ignore --stdin --no-index)
    [ -n "$ignored" ] && stale=$(printf '%s\n' "$stale" | grep -vxF -f <(printf '%s\n' "$ignored"))
    [ -n "$stale" ] && { echo "in the deployed copy but not in master (not deleted):"; echo "$stale" | sed 's/^/  /'; }
    ;;
  deployed)
    # The files may have just changed (a merge), so a running checkout shell
    # may be reloading: let that settle before looking for it.
    sleep 2
    stop "$repo" || exit 1
    running "$deployed" && { echo "deployed shell already running"; exit 0; }
    start "$deployed" || exit 1
    # Never both: check the checkout didn't come back or survive.
    sleep 1
    running "$repo" && { echo "the checkout shell is still running: stopping it"; stop "$repo" || exit 1; }
    ;;
  plugin)
    # A plugin from a repository of its own is linked into userPlugins/ of
    # both shells (git-ignored, so a deploy leaves it alone). Quickshell only
    # registers a new QML module when the shell starts: restart it after.
    case ${2:-} in
      link) "$repo/scripts/plugins.py" link "${3:?plugin dir}" "$repo" "$deployed" ;;
      unlink) "$repo/scripts/plugins.py" unlink "${3:?plugin id}" "$repo" "$deployed" ;;
      list) "$repo/scripts/plugins.py" list "$repo" ;;
      *) echo "usage: shell.sh plugin link <dir> | unlink <id> | list"; exit 1 ;;
    esac
    [ "${2:-}" = list ] || echo "restart the running shell to load the change (shell.sh restart, or the deployed one)"
    ;;
  *) sed -n '2,19p' "$0"; exit 1 ;;
esac
