#!/usr/bin/env python3
"""Unpack Alpine aarch64 packages into an initramfs, offline.

The phone has no network driver yet, so packages are resolved and downloaded
here and copied in. Debian-style "so:" and "cmd:" virtual dependencies are
resolved through the APKINDEX "p:" provides field.

    ./tools/add-pkg.py ../s666ln-work/initramfs fastfetch htop
"""
import io
import os
import re
import sys
import tarfile
import urllib.request

VER = "v3.25"
REPOS = ("main", "community")
BASE = f"https://dl-cdn.alpinelinux.org/alpine/{VER}"
ARCH = "aarch64"
CACHE = "/var/cache/apk-index"


def fetch(url, cache_name):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, cache_name)
    if not os.path.exists(path):
        with urllib.request.urlopen(url, timeout=60) as r:
            data = r.read()
        open(path, "wb").write(data)
    return open(path, "rb").read()


def load_index():
    pkgs = {}
    for repo in REPOS:
        blob = fetch(f"{BASE}/{repo}/{ARCH}/APKINDEX.tar.gz", f"{repo}.tar.gz")
        with tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz") as tf:
            raw = tf.extractfile("APKINDEX").read().decode()
        for stanza in raw.split("\n\n"):
            fields = {}
            for line in stanza.splitlines():
                if len(line) > 1 and line[1] == ":":
                    fields[line[0]] = line[2:]
            if "P" not in fields:
                continue
            fields["repo"] = repo
            pkgs[fields["P"]] = fields
            for prov in fields.get("p", "").split():
                name = prov.split("=")[0]
                pkgs.setdefault("#" + name, fields)
    return pkgs


def deps_of(pkg):
    out = []
    for d in pkg.get("D", "").split():
        d = d.split("=")[0].rstrip("<>~")
        if d.startswith("!"):
            continue
        out.append(d)
    return out


def resolve(index, wanted):
    seen, order, stack = set(), [], list(wanted)
    while stack:
        name = stack.pop()
        pkg = index.get(name) or index.get("#" + name)
        if not pkg or pkg["P"] in seen:
            continue
        seen.add(pkg["P"])
        order.append(pkg)
        stack.extend(deps_of(pkg))
    return order


def extract(pkg, dest):
    url = f"{BASE}/{pkg['repo']}/{ARCH}/{pkg['P']}-{pkg['V']}.apk"
    blob = fetch(url, f"{pkg['P']}-{pkg['V']}.apk")
    n = 0
    with tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz") as tf:
        for m in tf:
            base = os.path.basename(m.name)
            if base.startswith(".PKGINFO") or base.startswith(".SIGN"):
                continue
            if not m.isfile() and not m.isdir() and not m.issym():
                continue
            tf.extract(m, dest, set_attrs=True, numeric_owner=False, filter='fully_trusted')
            n += 1
    return url, n


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    dest, wanted = sys.argv[1], sys.argv[2:]
    index = load_index()
    for pkg in resolve(index, wanted):
        url, n = extract(pkg, dest)
        print(f"{pkg['P']}-{pkg['V']} ({n} files, {pkg['repo']})")


if __name__ == "__main__":
    main()
