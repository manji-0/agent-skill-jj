#!/usr/bin/env bash
# Manage per-repo task workspaces and global task↔workspace map.
set -euo pipefail

MAP="${JJ_TASK_MAP:-${HOME}/.config/jj/task-workspaces.json}"

die() { echo "jj-task: $*" >&2; exit 1; }

ensure_map() {
  local dir
  dir="$(dirname "$MAP")"
  mkdir -p "$dir"
  if [[ ! -f "$MAP" ]]; then
    printf '%s\n' '{"version":1,"repos":{}}' >"$MAP"
  fi
}

find_root() {
  if command -v jj >/dev/null 2>&1; then
    jj workspace root 2>/dev/null && return 0
  fi
  git rev-parse --show-toplevel 2>/dev/null
}

repo_key() {
  local root="$1"
  local url key
  url="$(git -C "$root" remote get-url origin 2>/dev/null || true)"
  if [[ -n "$url" ]]; then
    key="$(printf '%s' "$url" | sed -E 's#^(https://|git@|ssh://)##' \
      | sed -E 's#^github\.com[:/]/##' | sed -E 's#\.git$##' | tr '[:upper:]' '[:lower:]')"
    if [[ -n "$key" && "$key" != "$url" ]]; then
      printf '%s' "$key"
      return 0
    fi
  fi
  python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$root"
}

py() {
  python3 - "$@" <<'PY'
import json, os, sys, datetime

map_path = os.environ["MAP"]
cmd = sys.argv[1]

def load():
    with open(map_path, encoding="utf-8") as f:
        return json.load(f)

def save(data):
    os.makedirs(os.path.dirname(map_path) or ".", exist_ok=True)
    with open(map_path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")

def repo_entry(data, key):
    return data.setdefault("repos", {}).setdefault(key, {})

if cmd == "repo_init":
    root, tasks_root, trunk = sys.argv[2], sys.argv[3], sys.argv[4]
    key = sys.argv[5]
    data = load()
    ent = repo_entry(data, key)
    ent["main_workspace"] = root
    ent["tasks_root"] = tasks_root
    ent["trunk"] = trunk
    ent.setdefault("tasks", {})
    save(data)
    print(key)

elif cmd == "register":
    key, slug, workspace, ws_name, bookmark, phase = sys.argv[2:8]
    data = load()
    ent = repo_entry(data, key)
    ent.setdefault("tasks", {})[slug] = {
        "workspace": workspace,
        "jj_workspace_name": ws_name,
        "bookmark": bookmark,
        "phase": phase,
        "pr_url": None,
        "created_at": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
    }
    save(data)

elif cmd == "list":
    key, show_all = sys.argv[2], sys.argv[3] == "1"
    data = load()
    ent = data.get("repos", {}).get(key)
    if not ent:
        sys.exit(0)
    for slug, t in sorted(ent.get("tasks", {}).items()):
        if not show_all and t.get("phase") == "merged":
            continue
        phase = t.get("phase", "?")
        print(f"{slug}\t{phase}\t{t.get('workspace', '')}")

elif cmd == "show":
    key, slug = sys.argv[2], sys.argv[3]
    data = load()
    t = data.get("repos", {}).get(key, {}).get("tasks", {}).get(slug)
    if not t:
        sys.exit(1)
    for k, v in t.items():
        print(f"{k}: {v}")

elif cmd == "path":
    key, slug = sys.argv[2], sys.argv[3]
    data = load()
    t = data.get("repos", {}).get(key, {}).get("tasks", {}).get(slug)
    if not t:
        sys.exit(1)
    print(t["workspace"])

elif cmd == "get_repo":
    key, field = sys.argv[2], sys.argv[3]
    data = load()
    ent = data.get("repos", {}).get(key, {})
    v = ent.get(field)
    if v is None:
        sys.exit(1)
    print(v)

elif cmd == "set":
    key, slug = sys.argv[2], sys.argv[3]
    data = load()
    t = data.get("repos", {}).get(key, {}).get("tasks", {}).get(slug)
    if not t:
        sys.exit(1)
    i = 4
    while i < len(sys.argv):
        opt = sys.argv[i]
        if opt == "--phase" and i + 1 < len(sys.argv):
            t["phase"] = sys.argv[i + 1]
            i += 2
        elif opt == "--pr" and i + 1 < len(sys.argv):
            t["pr_url"] = sys.argv[i + 1]
            i += 2
        elif opt == "--bookmark" and i + 1 < len(sys.argv):
            t["bookmark"] = sys.argv[i + 1]
            i += 2
        else:
            i += 1
    save(data)

elif cmd == "done":
    key, slug, forget = sys.argv[2], sys.argv[3], sys.argv[4] == "1"
    data = load()
    tasks = data.get("repos", {}).get(key, {}).get("tasks", {})
    t = tasks.get(slug)
    if not t:
        sys.exit(1)
    if forget:
        del tasks[slug]
    else:
        t["phase"] = "merged"
    save(data)
    if forget:
        print(t.get("workspace", ""))
PY
}

repo_init() {
  local root tasks_root trunk key
  root="$(find_root)" || die "not inside a repo"
  root="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$root")"
  tasks_root="$root/.worktrees"
  trunk="main@origin"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --tasks-root) tasks_root="$2"; shift 2 ;;
      --trunk) trunk="$2"; shift 2 ;;
      *) die "unknown option: $1" ;;
    esac
  done
  ensure_map
  key="$(repo_key "$root")"
  MAP="$MAP" py repo_init "$root" "$tasks_root" "$trunk" "$key"
  echo "Registered repo: $key"
  echo "  main_workspace: $root"
  echo "  tasks_root:     $tasks_root"
  echo "  trunk:          $trunk"
}

resolve_key() {
  local root
  root="$(find_root)" || die "not inside a repo"
  root="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$root")"
  repo_key "$root"
}

find_main_workspace() {
  local key ws
  key="$(resolve_key)"
  ws="$(MAP="$MAP" py get_repo "$key" main_workspace 2>/dev/null || true)"
  if [[ -z "$ws" ]]; then
    find_root
  else
    printf '%s' "$ws"
  fi
}

start_task() {
  local slug bookmark key main tasks_root trunk dest ws_name
  slug="${1:?slug required}"
  bookmark="$slug"
  shift
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --bookmark) bookmark="$2"; shift 2 ;;
      *) die "unknown option: $1" ;;
    esac
  done
  command -v jj >/dev/null || die "jj not found"
  ensure_map
  main="$(find_main_workspace)"
  key="$(repo_key "$main")"
  MAP="$MAP" py get_repo "$key" main_workspace >/dev/null 2>&1 || {
    die "repo not registered — run 'jj-task repo init' from $main"
  }
  tasks_root="$(MAP="$MAP" py get_repo "$key" tasks_root)"
  trunk="$(MAP="$MAP" py get_repo "$key" trunk)"
  dest="$(python3 -c 'import os; print(os.path.join(os.path.realpath(a), b))' "$tasks_root" "$slug")"
  ws_name="$slug"

  if [[ -d "$dest" ]]; then
    die "workspace path already exists: $dest"
  fi

  mkdir -p "$(dirname "$dest")"
  (cd "$main" && jj git fetch && jj workspace add --name "$ws_name" -r "$trunk" "$dest")

  MAP="$MAP" py register "$key" "$slug" "$dest" "$ws_name" "$bookmark" "draft"
  echo "$dest"
  echo "Registered task: $slug (phase: draft, bookmark: $bookmark)"
}

usage() {
  cat <<EOF
Usage: jj-task <command> [args]

Commands:
  repo init [--tasks-root PATH] [--trunk REV]   Register repo in global map
  start <slug> [--bookmark NAME]                Create task workspace from trunk
  list [--all]                                  List tasks for current repo
  show <slug>                                   Show task metadata
  path <slug>                                   Print workspace path
  cd <slug>                                     cd to workspace (exec shell)
  set <slug> [--phase draft|in_review|merged] [--pr URL] [--bookmark NAME]
  done <slug> [--forget]                        Mark merged or remove from map

Map file: $MAP
EOF
}

main() {
  local cmd="${1:-}"
  [[ -n "$cmd" ]] || { usage; exit 1; }
  shift
  case "$cmd" in
    repo)
      [[ "${1:-}" == "init" ]] || die "usage: jj-task repo init"
      shift
      repo_init "$@"
      ;;
    start) start_task "$@" ;;
    list)
      ensure_map
      key="$(resolve_key)"
      if [[ "${1:-}" == "--all" ]]; then
        MAP="$MAP" py list "$key" 1
      else
        MAP="$MAP" py list "$key" 0
      fi
      ;;
    show)
      slug="${1:?slug required}"
      ensure_map
      MAP="$MAP" py show "$(resolve_key)" "$slug" || die "unknown task: $slug"
      ;;
    path)
      slug="${1:?slug required}"
      ensure_map
      MAP="$MAP" py path "$(resolve_key)" "$slug" || die "unknown task: $slug"
      ;;
    cd)
      slug="${1:?slug required}"
      dest="$(jj-task path "$slug")"
      cd "$dest" && exec "${SHELL:-/bin/bash}"
      ;;
    set)
      slug="${1:?slug required}"
      shift
      ensure_map
      MAP="$MAP" py set "$(resolve_key)" "$slug" "$@" || die "unknown task: $slug"
      ;;
    done)
      slug="${1:?slug required}"
      local forget=0
      shift
      [[ "${1:-}" == "--forget" ]] && forget=1
      ensure_map
      key="$(resolve_key)"
      if [[ "$forget" -eq 1 ]]; then
        dest="$(MAP="$MAP" py done "$key" "$slug" 1 || true)"
        if [[ -n "$dest" ]] && command -v jj >/dev/null; then
          (cd "$dest" && jj workspace forget 2>/dev/null) || true
        fi
        echo "Removed task: $slug"
      else
        MAP="$MAP" py done "$key" "$slug" 0 || die "unknown task: $slug"
        echo "Marked merged: $slug"
      fi
      ;;
    -h|--help|help) usage ;;
    *) die "unknown command: $cmd (try jj-task help)" ;;
  esac
}

main "$@"
