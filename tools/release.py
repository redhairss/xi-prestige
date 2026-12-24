"""Makes a Prestige release for the launcher's Mods page in one go.

    python3 tools/release.py --forever v0.5.7 --server <server folder> [--version 0.3.1] [--kit <launcher folder>] [--publish]

1. Runs tests/test_prestige.lua against that server's own code (needs luajit). Stops if anything fails.
2. Adds the Forever version to mod.json's "supports" (the versions it was tested on are kept), and sets the version
   in mod.json and in prestige.lua (X.VERSION) when --version is given.
3. Builds dist/prestige-<version>.zip, dist/mod.json and dist/SHA256SUMS.txt: the three downloads the launcher needs.
4. With --kit, checks mod.json with the launcher's own check (launcher_mods.check_manifest).
5. With --publish: commits, tags v<version>, pushes, and makes the GitHub release with the three files (needs gh).

Without --publish nothing leaves this computer, so it is safe to run to see what a release would be.
After publishing, scan the zip on VirusTotal (the Mods page review asks for the link).
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOD = os.path.join(ROOT, "mod")
DIST = os.path.join(ROOT, "dist")
LUA = os.path.join(MOD, "files", "prestige", "lua", "prestige.lua")
ZIP_FILES = ["files", "install.py", "mod.json", "README.md", "LICENSE"]


def fail(text):
    print("STOPPED: " + text)
    sys.exit(1)


def run(cmd, **kw):
    print("  $ " + " ".join(cmd))
    return subprocess.run(cmd, cwd=ROOT, **kw)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--forever", required=True, help="the Forever version it was tested on, like v0.5.7")
    ap.add_argument("--server", required=True, help="that version's server folder (the tests run against it)")
    ap.add_argument("--version", help="the new Prestige version, like 0.3.1 (default: keep mod.json's)")
    ap.add_argument("--kit", help="the launcher folder, to check mod.json with the launcher's own code")
    ap.add_argument("--publish", action="store_true", help="commit, tag, push and make the GitHub release")
    a = ap.parse_args()

    if not re.fullmatch(r"v\d+\.\d+\.\d+", a.forever):
        fail("--forever must be like v0.5.7")
    if a.version and not re.fullmatch(r"\d+\.\d+\.\d+", a.version):
        fail("--version must be like 0.3.1")

    print("1. Tests against " + a.server)
    test = run(["luajit", "tests/test_prestige.lua", a.server], capture_output=True, text=True)
    last = ((test.stdout or "") + (test.stderr or "")).strip().splitlines()[-1:] or ["(no output)"]
    print("  " + last[0])
    if test.returncode != 0 or not last[0].startswith("ALL PASSED"):
        fail("the tests failed on this server: fix that before releasing")

    print("2. mod.json and the version")
    path = os.path.join(MOD, "mod.json")
    with open(path, encoding="utf-8") as f:
        man = json.load(f)
    version = a.version or man["version"]
    sup = [v for v in man.get("supports", []) if not v.endswith("*")]
    if a.forever not in sup:
        sup.append(a.forever)
    sup.sort(key=lambda v: [int(x) for x in v[1:].split(".")])
    man["version"], man["supports"] = version, sup
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(man, f, indent=2)
        f.write("\n")
    with open(LUA, encoding="utf-8") as f:
        lua = f.read()
    lua, count = re.subn(r"X\.VERSION = '[^']*'", "X.VERSION = '%s'" % version, lua)
    if count != 1:
        fail("X.VERSION was not found once in prestige.lua")
    with open(LUA, "w", encoding="utf-8", newline="\n") as f:
        f.write(lua)
    for name in ("README.md", os.path.join("mod", "README.md")):   # the readme's version line follows
        with open(os.path.join(ROOT, name), encoding="utf-8") as f:
            text = f.read()
        text, count = re.subn(r"> Version \S+, tested on XI: Forever Offline [^.]*(?:\.\d+[^.]*)*\. Played",
                              lambda m: "> Version %s, tested on XI: Forever Offline %s. Played" % (version, ", ".join(sup)), text)
        if count != 1:
            fail("the version line was not found once in " + name)
        with open(os.path.join(ROOT, name), "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    print("  version %s, supports %s" % (version, ", ".join(sup)))

    if a.kit:
        sys.dont_write_bytecode = True  # (no __pycache__ left in the launcher's folder)
        sys.path.insert(0, a.kit)
        try:
            import launcher_mods
            problems = launcher_mods.check_manifest(man)
        except Exception as problem:
            fail("could not use the launcher's check: %s" % problem)
        if problems:
            fail("the launcher finds problems in mod.json: " + "; ".join(problems))
        print("  the launcher's check: no problems")

    print("3. Building the three downloads")
    os.makedirs(DIST, exist_ok=True)
    zip_name = "prestige-%s.zip" % version
    zip_path = os.path.join(DIST, zip_name)
    if os.path.exists(zip_path):
        os.remove(zip_path)
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        for item in ZIP_FILES:
            full = os.path.join(MOD, item)
            if os.path.isdir(full):
                for base, dirs, files in os.walk(full):
                    dirs[:] = [d for d in dirs if d != "__pycache__"]
                    for name in sorted(files):
                        p = os.path.join(base, name)
                        z.write(p, os.path.relpath(p, MOD))
            else:
                z.write(full, item)
    with open(path, "rb") as src, open(os.path.join(DIST, "mod.json"), "wb") as out:
        out.write(src.read())
    sums = []
    for name in (zip_name, "mod.json"):
        with open(os.path.join(DIST, name), "rb") as f:
            sums.append("%s  %s" % (hashlib.sha256(f.read()).hexdigest(), name))
    with open(os.path.join(DIST, "SHA256SUMS.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(sums) + "\n")
    for line in sums:
        print("  " + line)

    if not a.publish:
        print("Ready in dist/. Nothing was published (add --publish to release it).")
        return

    print("4. Publishing v" + version)
    tag = "v" + version
    if run(["git", "rev-parse", "-q", "--verify", "refs/tags/" + tag], capture_output=True).returncode == 0:
        fail(tag + " already exists: give a new --version")
    run(["git", "add", "-A"], check=True)
    run(["git", "commit", "-q", "-m", "Prestige %s: tested on Forever %s" % (version, a.forever)], check=False)
    run(["git", "tag", tag], check=True)
    run(["git", "push", "-q", "origin", "HEAD", tag], check=True)
    notes = "Supports XI: Forever Offline %s. See CHANGELOG.md for what changed." % ", ".join(sup)
    run(["gh", "release", "create", tag, "--title", "Prestige " + version, "--notes", notes,
         zip_path, os.path.join(DIST, "mod.json"), os.path.join(DIST, "SHA256SUMS.txt")], check=True)
    print("Published. Now scan dist/%s on https://www.virustotal.com/ (its SHA-256 is the first line above)." % zip_name)


if __name__ == "__main__":
    main()
