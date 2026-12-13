"""Print the project list for the `p` picker, one tab-separated row per project.

Projects come from three places, merged by git remote (or by name when a local
folder has no remote):

  1. git repos under ~/Programming (fast, always fresh),
  2. folders Claude Code sessions ran in (~/.claude/projects), which also finds
     repos outside ~/Programming and projects that have since moved away,
  3. the repos of every logged-in `gh` account (cached, refreshed in the
     background when older than 10 minutes, so the picker never waits on the
     network).

Row fields: name, age, kind+description, path, url, gh-account. fzf shows the
first three; `p` reads the last three to act on the choice.

Usage: p_list.py [--all] | --preview PATH URL | --refresh-gh
"""
import glob
import json
import os
import re
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
ROOT = os.path.join(HOME, "Programming")
CACHE = os.path.join(HOME, ".cache", "p")
GH_CACHE = os.path.join(CACHE, "gh.json")
CLAUDE_CACHE = os.path.join(CACHE, "claude.json")
SKIP = ("/private/", "/var/folders/", "/tmp/", "/node_modules/", "/.cache/")


def git_root(path):
    """Walk up to the folder holding .git; worktrees map back to their repo."""
    path = re.sub(r"/(\.github/|\.claude/|\.)worktrees/.*$", "", path)
    while path.startswith(HOME) and path != HOME:
        if os.path.exists(os.path.join(path, ".git")):
            return path
        path = os.path.dirname(path)
    return None


def remote_key(url):
    """git@github.com:Owner/Repo.git -> owner/repo, so local and GitHub match."""
    m = re.search(r"github\.com[:/]([^/]+/[^/\s]+?)(\.git)?$", url or "")
    return m.group(1).lower() if m else None


def origin_url(repo):
    try:
        text = open(os.path.join(repo, ".git", "config"), errors="ignore").read()
    except OSError:
        return None  # a worktree or submodule: .git is a file, skip the remote
    m = re.search(r'\[remote "origin"\][^\[]*?url\s*=\s*(\S+)', text)
    return m.group(1) if m else None


def last_touched(repo):
    times = [os.path.getmtime(p) for p in (
        os.path.join(repo, ".git", "logs", "HEAD"),
        os.path.join(repo, ".git", "index")) if os.path.exists(p)]
    return max(times, default=os.path.getmtime(repo))


def readme_line(repo):
    """First line of prose in the README, as a fallback description."""
    for name in ("README.md", "readme.md", "README.rst", "README"):
        try:
            with open(os.path.join(repo, name), errors="ignore") as fh:
                for i, line in enumerate(fh):
                    line = line.strip()
                    if i > 40:
                        break
                    if line and not line.startswith(("#", "<", "[", "!", "=", "-", "`", "|", ">")):
                        return line[:100]
        except OSError:
            continue
    return ""


def claude_folders():
    """{folder: last session time}, re-reading only session dirs that changed."""
    try:
        cache = json.load(open(CLAUDE_CACHE))
    except (OSError, ValueError):
        cache = {}
    out = {}
    for d in glob.glob(os.path.join(HOME, ".claude", "projects", "*")):
        files = glob.glob(os.path.join(d, "*.jsonl"))
        if not files:
            continue
        newest = max(files, key=os.path.getmtime)
        mtime = os.path.getmtime(newest)
        hit = cache.get(d)
        if hit and hit[0] == mtime:
            cwd = hit[1]
        else:
            cwd = None
            with open(newest, errors="ignore") as fh:
                for i, line in enumerate(fh):
                    if i > 50:
                        break
                    m = re.search(r'"cwd":"([^"]+)"', line)
                    if m:
                        cwd = m.group(1)
                        break
        cache[d] = [mtime, cwd]
        if cwd:
            out[cwd] = max(out.get(cwd, 0), mtime)
    os.makedirs(CACHE, exist_ok=True)
    json.dump(cache, open(CLAUDE_CACHE, "w"))
    return out


def gh_accounts():
    out = subprocess.run(["gh", "auth", "status"], capture_output=True, text=True)
    return re.findall(r"account (\S+)", out.stdout + out.stderr)


def refresh_gh():
    repos = []
    for acct in gh_accounts():
        token = subprocess.run(["gh", "auth", "token", "--user", acct],
                               capture_output=True, text=True).stdout.strip()
        res = subprocess.run(
            ["gh", "repo", "list", acct, "--limit", "1000", "--json",
             "nameWithOwner,pushedAt,isFork,isArchived,description,url"],
            capture_output=True, text=True, env={**os.environ, "GH_TOKEN": token})
        for r in json.loads(res.stdout or "[]"):
            r["account"] = acct
            repos.append(r)
    os.makedirs(CACHE, exist_ok=True)
    json.dump(repos, open(GH_CACHE + ".new", "w"))
    os.replace(GH_CACHE + ".new", GH_CACHE)


def gh_repos():
    """Cached GitHub list; a stale or missing cache refreshes in the background."""
    age = time.time() - os.path.getmtime(GH_CACHE) if os.path.exists(GH_CACHE) else None
    if age is None or age > 600:  # 10 minutes
        subprocess.Popen([sys.executable, "-I", __file__, "--refresh-gh"],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         start_new_session=True)
    try:
        return json.load(open(GH_CACHE))
    except (OSError, ValueError):
        return []


def label(repo):
    """Path relative to ~/Programming, so two clones of one repo stay apart."""
    if repo.startswith(ROOT + "/"):
        return repo[len(ROOT) + 1:]
    parts = repo.replace(HOME, "~").split("/")
    return "/".join(parts[:2] + (["…"] if len(parts) > 3 else []) + parts[-1:]) if len(parts) > 2 else "/".join(parts)


def age(ts):
    d = (time.time() - ts) / 86400
    if d < 1:
        return "today"
    if d < 30:
        return f"{int(d)}d"
    if d < 365:
        return f"{int(d / 30)}mo"
    return f"{int(d / 365)}y"


def ts_of(iso):
    return time.mktime(time.strptime(iso[:10], "%Y-%m-%d")) if iso else 0


def rows(show_all):
    # Local repos: the ~/Programming scan plus every repo Claude has run in.
    found = subprocess.run(
        ["fd", "-H", "-t", "d", "^\\.git$", "--max-depth", "4", "-E", "node_modules",
         "-E", "tmp", "-E", "worktrees", ROOT], capture_output=True, text=True).stdout
    repos = {p.rstrip("/")[:-5] for p in found.split()}
    sessions = claude_folders()
    used = {}
    gone = {}
    for folder, ts in sessions.items():
        if any(s in folder + "/" for s in SKIP) or "worktrees/" in folder and not os.path.exists(folder):
            continue
        root = git_root(folder) if os.path.exists(folder) else None
        if root:
            repos.add(root)
            used[root] = max(used.get(root, 0), ts)
        elif not os.path.exists(folder) and folder.startswith(HOME):
            gone[folder] = max(gone.get(folder, 0), ts)

    gh = {remote_key(r["url"]): r for r in gh_repos()}
    local_keys, local_names, out = set(), set(), []
    for repo in repos:
        url = origin_url(repo)
        key = remote_key(url)
        meta = gh.get(key, {})
        local_keys.add(key)
        local_names.add(os.path.basename(repo).lower())
        ts = max(last_touched(repo), used.get(repo, 0))
        desc = meta.get("description") or readme_line(repo)
        mark = "\033[32m●\033[0m" if os.path.exists(os.path.join(repo, "Makefile")) else "\033[90m○\033[0m"
        web = f"https://github.com/{key}" if key else ""
        out.append((ts, label(repo), f"{mark} {desc}", repo, web, ""))

    if show_all:
        for key, r in gh.items():
            name = key.split("/")[1] if key else ""
            if not key or key in local_keys or name in local_names or r["isFork"] or r["isArchived"]:
                continue
            desc = f"\033[34m☁ {r['nameWithOwner']}\033[0m {r.get('description') or ''}"
            out.append((ts_of(r["pushedAt"]), name, desc, "", r["url"], r["account"]))
        for folder, ts in gone.items():
            if any(folder.startswith(g + "/") for g in gone):
                continue  # a subfolder of a gone project: the project row covers it
            if os.path.basename(folder).lower() in local_names:
                continue  # moved: the live copy is already listed
            short = folder.replace(HOME, "~")
            out.append((ts, label(folder), f"\033[31m✗ gone\033[0m {short}", folder, "", ""))

    for ts, name, desc, path, url, acct in sorted(out, reverse=True):
        print(f"\033[36m{name}\033[0m\t\033[90m{age(ts):>5}\033[0m\t{desc}\t{path}\t{url}\t{acct}")


def preview(path, url):
    if path and os.path.isdir(path):
        print(path.replace(HOME, "~"))
        if url:
            print(url)
        mk = os.path.join(path, "Makefile")
        if os.path.exists(mk):
            # List targets by reading the file; never run make in a preview.
            targets = re.findall(r"^([a-zA-Z][\w-]*):", open(mk, errors="ignore").read(), re.M)
            print("\nmake: " + " ".join(dict.fromkeys(targets)))
        else:
            print("\nno Makefile")
        print()
        for name in ("README.md", "readme.md", "README.rst", "README"):
            f = os.path.join(path, name)
            if os.path.exists(f):
                print("".join(open(f, errors="ignore").readlines()[:60]))
                break
    elif path:
        print(f"{path.replace(HOME, '~')}\n\nThis folder no longer exists. Claude last worked here.")
    else:
        print(f"{url}\n\nOnly on GitHub. Enter clones it into ~/Programming.")


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["--refresh-gh"]:
        refresh_gh()
    elif args[:1] == ["--preview"]:
        preview(*(args[1:] + ["", ""])[:2])
    else:
        rows("--all" in args)
