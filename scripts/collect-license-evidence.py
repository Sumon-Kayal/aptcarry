#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 AptCarry contributors
"""Collect package/license evidence from a disposable native build environment."""
import argparse
import gzip
import hashlib
import os
from pathlib import Path
import subprocess


def command(*args):
    return subprocess.check_output(args, env={**os.environ, "LC_ALL": "C"}, text=True)


def collect(output, package, binaries):
    output.mkdir(parents=True, exist_ok=False)
    notices = output / "copyright"
    notices.mkdir()
    fields = ("${db:Status-Abbrev}\t${binary:Package}\t${Version}\t${Architecture}\t"
              "${source:Package}\t${source:Version}\t${Pre-Depends}\t${Depends}\t"
              "${Recommends}\t${Provides}\n")
    records = [line.split("\t") for line in command("dpkg-query", "-W", "-f=" + fields).splitlines()]
    installed = sorted((row for row in records if row[0].startswith("ii")), key=lambda row: row[1])
    (output / "installed-packages.tsv").write_text(
        "status\tpackage\tversion\tarchitecture\tsource\tsource_version\tpre_depends\tdepends\trecommends\tprovides\n"
        + "".join("\t".join(row) + "\n" for row in installed), encoding="utf-8")
    (output / "package-status.txt").write_text(command("dpkg-query", "-s", package), encoding="utf-8")
    (output / "package-files.txt").write_text(command("dpkg-query", "-L", package), encoding="utf-8")
    (output / "apt-dependency-candidates.txt").write_text(command(
        "apt-cache", "depends", "--recurse", "--installed", "--no-suggests", "--no-conflicts",
        "--no-breaks", "--no-replaces", "--no-enhances", package), encoding="utf-8")
    (output / "os-release.txt").write_bytes(Path("/etc/os-release").read_bytes())
    index = ["package\tversion\tpath\tsha256\tstatus\n"]
    for row in installed:
        name, version = row[1:3]
        candidates = [Path("/usr/share/doc") / n / file for n in dict.fromkeys((name, name.split(":", 1)[0]))
                      for file in ("copyright", "copyright.gz")]
        source = next((p for p in candidates if p.is_file()), None)
        if source is None:
            index.append(f"{name}\t{version}\t\t\tmissing\n")
            continue
        try:
            data = gzip.decompress(source.read_bytes()) if source.suffix == ".gz" else source.read_bytes()
        except (OSError, EOFError):
            index.append(f"{name}\t{version}\t{source}\t\tunreadable\n")
            continue
        digest = hashlib.sha256(data).hexdigest()
        (notices / (digest + ".txt")).write_bytes(data)
        index.append(f"{name}\t{version}\t{source}\t{digest}\tpresent\n")
    (output / "copyright-index.tsv").write_text("".join(index), encoding="utf-8")
    common = output / "common-licenses"
    common.mkdir()
    for path in sorted(Path("/usr/share/common-licenses").iterdir()):
        if path.is_file():
            (common / path.name).write_bytes(path.read_bytes())
    for binary in binaries:
        path = Path(binary)
        (output / (path.name + "-dynamic.txt")).write_text(command("readelf", "-d", str(path)), encoding="utf-8")
        (output / (path.name + "-linkage.txt")).write_text(command("ldd", str(path)), encoding="utf-8")
    (output / "SCOPE.txt").write_text(
        "Evidence from this native build environment, not an SPDX SBOM or license clearance.\n"
        "Installed package inventory is a superset of build/runtime dependencies and includes unrelated runner packages.\n"
        "APT candidate graph may contain alternatives and virtual packages; resolve with installed versions and linkage.\n"
        "Missing copyright documents are unresolved evidence, not permission. Review exact package contents and notices.\n"
        "Only run linkage checks on trusted, newly built binaries in disposable environments.\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="new output directory")
    parser.add_argument("--package", default="aptcarry")
    parser.add_argument("--binary", action="append", default=[], help="trusted installed ELF binary (repeatable)")
    args = parser.parse_args()
    collect(args.output, args.package, args.binary)
