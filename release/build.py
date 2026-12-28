"""Make the two zip files of a release.

Usage: python3 release/build.py HERCULES_ZIP WC3270_FOLDER LISTINGS_FOLDER OUTPUT_FOLDER

  PICO-OS.zip          everything, with Hercules and wc3270 for Windows
  PICO-OS-update.zip   the same without those two, for people who have
                       PICO/OS already

HERCULES_ZIP is the 64-bit Windows zip of the Hercules release.
WC3270_FOLDER holds wc3270.exe and its LICENSE.txt. LISTINGS_FOLDER holds
the .lst files that the assembler made. Neither zip may hold system.disk:
that is the name of the user's own disk.
"""
import subprocess
import sys
import time
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NOTES = ROOT / "release" / "notes"
MAKERS = ("hercules/", "wc3270/")


def tracked(folder):
    """The files of a folder that are in the repository, and nothing else."""
    names = subprocess.check_output(["git", "ls-files", "-z", folder], cwd=ROOT, text=True)
    return [ROOT / name for name in names.split("\0") if name]


def collect(hercules, wc3270, listings):
    files = {}
    for path in tracked("run"):
        name = path.relative_to(ROOT / "run").as_posix()
        if name != "README.md":     # that one is for the project page
            files[name] = path.read_bytes()
    for path in tracked("source"):
        files["source/" + path.name] = path.read_bytes()
        if path.suffix == ".asm":
            listing = listings / (path.stem + ".lst")
            files["source/" + listing.name] = listing.read_bytes()
    files["LICENSE.txt"] = (ROOT / "LICENSE").read_bytes()
    with zipfile.ZipFile(hercules) as package:
        for name in package.namelist():
            if not name.endswith("/"):
                files["hercules/" + name] = package.read(name)
    for path in tracked("release/notes/hercules"):
        files["hercules/" + path.relative_to(NOTES / "hercules").as_posix()] = path.read_bytes()
    for name in ("wc3270.exe", "LICENSE.txt"):
        files["wc3270/" + name] = (wc3270 / name).read_bytes()
    files["wc3270/README.txt"] = (NOTES / "wc3270-README.txt").read_bytes()
    for name in files:
        assert name.lower() not in ("system/system.disk", "system/terminal.wc3270"), name
    return files


def write(target, files):
    now = time.localtime()[:6]
    with zipfile.ZipFile(target, "w") as out:
        for name in sorted(files):
            info = zipfile.ZipInfo(name, now)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = (0o755 if name.endswith(".sh") else 0o644) << 16
            out.writestr(info, files[name])
    print(f"{target}: {len(files)} files, {target.stat().st_size} bytes")


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    hercules, wc3270, listings, output = map(Path, sys.argv[1:])
    files = collect(hercules, wc3270, listings)
    output.mkdir(parents=True, exist_ok=True)
    write(output / "PICO-OS.zip", files)
    update = {name: data for name, data in files.items() if not name.startswith(MAKERS)}
    write(output / "PICO-OS-update.zip", update)


main()
