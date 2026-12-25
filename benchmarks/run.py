#!/usr/bin/env python3
"""Runs the same work through dal and git and prints a Markdown table."""
import argparse
import os
import platform
import random
import shutil
import statistics
import subprocess
import tempfile
import time

parser = argparse.ArgumentParser()
parser.add_argument("--dal", default="./dal")
parser.add_argument("--files", type=int, default=10000)
parser.add_argument("--commits", type=int, default=300)
parser.add_argument("--rounds", type=int, default=5)
options = parser.parse_args()
dal = os.path.abspath(options.dal)

root = tempfile.mkdtemp(prefix="dal-bench-")
env = dict(
    os.environ,
    XDG_CONFIG_HOME=root + "/config",
    DAL_NAME="Bench",
    DAL_EMAIL="bench@example.com",
    GIT_CONFIG_GLOBAL="/dev/null",
    GIT_CONFIG_SYSTEM="/dev/null",
    GIT_AUTHOR_NAME="Bench",
    GIT_AUTHOR_EMAIL="bench@example.com",
    GIT_COMMITTER_NAME="Bench",
    GIT_COMMITTER_EMAIL="bench@example.com",
)
words = ["alpha", "branch", "commit", "delta", "engine", "folder", "graph", "hash", "index", "join", "kernel", "leaf"]


def run(folder, *commands):
    for command in commands:
        done = subprocess.run(command, cwd=folder, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
        if done.returncode != 0:
            raise SystemExit(f"{' '.join(command)}: exit {done.returncode}\n{done.stderr}")


def text(source, lines):
    return "".join(" ".join(source.choices(words, k=8)) + f" {source.randrange(10**6)}\n" for _ in range(lines))


def write(folder, path, data):
    full = os.path.join(folder, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as file:
        file.write(data)


def path_of(i):
    return f"src/p{i % 40}/m{i % 400}/file{i}.txt"


def fill(folder):
    source = random.Random(1)
    for i in range(options.files):
        write(folder, path_of(i), text(source, source.randrange(10, 120)))


def size(folder):
    return sum(os.path.getsize(os.path.join(base, name)) for base, _, names in os.walk(folder) for name in names)


rows = []


def compare(name, git, dal_work, before=lambda tool: None, rounds=options.rounds):
    times = {"git": [], "dal": []}
    for _ in range(rounds):
        for tool, work in (("git", git), ("dal", dal_work)):
            before(tool)
            start = time.perf_counter()
            work()
            times[tool].append((time.perf_counter() - start) * 1000)
    a, b = statistics.median(times["git"]), statistics.median(times["dal"])
    rows.append((name, f"{a:.1f} ms", f"{b:.1f} ms", f"{a / b:.2f}x"))
    print(name, rows[-1][1:], flush=True)


places = {tool: f"{root}/{tool}" for tool in ("git", "dal")}
for place in places.values():
    fill(place)
# files older than the current second are what a real working tree has
time.sleep(1.1)


def reset(tool):
    shutil.rmtree(f"{places[tool]}/.{tool}", ignore_errors=True)
    run(places[tool], ["git", "init", "-q", "-b", "main"] if tool == "git" else [dal, "init"])


G, D = places["git"], places["dal"]
compare(
    f"First commit of {options.files} files",
    lambda: run(G, ["git", "add", "-A"], ["git", "commit", "-q", "-m", "first"]),
    lambda: run(D, [dal, "commit", "-m", "first"]),
    reset,
)
compare("Status, nothing changed", lambda: run(G, ["git", "status"]), lambda: run(D, [dal, "status"]))

turn = {"git": 0, "dal": 0}


def touch(tool):
    turn[tool] += 1
    write(places[tool], path_of(turn[tool]), text(random.Random(turn[tool]), 50))


compare(
    "Commit one changed file",
    lambda: run(G, ["git", "add", "-A"], ["git", "commit", "-q", "-m", "one"]),
    lambda: run(D, [dal, "commit", "-m", "one"]),
    touch,
)
for i in range(options.commits):
    for tool, place in places.items():
        source = random.Random(1000 + i)
        for _ in range(5):
            path = path_of(source.randrange(options.files))
            with open(os.path.join(place, path)) as file:
                lines = file.readlines()
            lines.insert(source.randrange(len(lines) + 1), text(source, 1))
            write(place, path, "".join(lines))
    run(G, ["git", "add", "-A"], ["git", "commit", "-q", "-m", f"commit {i}"])
    run(D, [dal, "commit", "-m", f"commit {i}"])
compare("Log, 300 commits", lambda: run(G, ["git", "log", "-n", "300"]), lambda: run(D, [dal, "log", "-n", "300"]))
compare(
    "Diff across 200 commits",
    lambda: run(G, ["git", "diff", "HEAD~200", "HEAD"]),
    lambda: run(D, [dal, "diff", "@~200", "@"]),
)
run(G, ["git", "branch", "old", "HEAD~200"])
run(D, [dal, "branch", "old", "@~200"])
compare(
    "Switch 200 commits back and forth",
    lambda: run(G, ["git", "switch", "-q", "old"], ["git", "switch", "-q", "main"]),
    lambda: run(D, [dal, "switch", "old"], [dal, "switch", "main"]),
)
compare("Pack everything", lambda: run(G, ["git", "gc", "-q"]), lambda: run(D, [dal, "gc"]), rounds=1)
disk = (size(G + "/.git"), size(D + "/.dal"))


def clean(tool):
    shutil.rmtree(f"{root}/{tool}-copy", ignore_errors=True)


compare(
    "Clone, full history",
    lambda: run(root, ["git", "clone", "-q", "--no-local", G, "git-copy"]),
    lambda: run(root, [dal, "clone", D, "dal-copy", "--full"]),
    clean,
)
run(G, ["git", "config", "uploadpack.allowFilter", "true"])
compare(
    "Clone, contents on demand",
    lambda: run(root, ["git", "clone", "-q", "--no-local", "--filter=blob:none", G, "git-copy"]),
    lambda: run(root, [dal, "clone", D, "dal-copy"]),
    clean,
)
rows.append(("Size on disk when packed", f"{disk[0] / 1e6:.1f} MB", f"{disk[1] / 1e6:.1f} MB", f"{disk[0] / disk[1]:.2f}x"))
shutil.rmtree(root)

print()
version = subprocess.run(["git", "--version"], capture_output=True, text=True).stdout.strip()
print(f"{version}, {platform.system()} {platform.release()}, {os.cpu_count()} threads, median of {options.rounds} rounds\n")
print("| Work | git | dal | dal is |\n|---|---:|---:|---:|")
for row in rows:
    print("| " + " | ".join(row) + " |")
