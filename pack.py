#!/usr/bin/env python3
"""Builds the extensions' packages from their sources, and checks the catalog.

    python3 pack.py ZebraMan17/time   builds time's package from its source,
                                      and puts its version and SHA-256 in
                                      index.toml
    python3 pack.py --all             the same, for every extension here
    python3 pack.py --check           checks index.toml and the sources:
                                      each extension is where its id says,
                                      and its package hashes to its sha256

An extension `ZebraMan17/time` has its source in
extensions/sources/z/ZebraMan17/time/: the folder of its author's
username, in the folder of that name's first letter, lowercased. That holds
src/, Cargo.toml and Cargo.lock, and its icon, icon.png, if it has one. Its
package, built from them, is kept apart, in the same place under
extensions/packages/: extensions/packages/z/ZebraMan17/time.oext.

Packing needs OpenEdit's `oext` on the PATH, or OpenEdit's repository
checked out beside this one, and Rust's wasm32-wasip2 target.
"""

import hashlib
import re
import shutil
import subprocess
import sys
import tomllib
import unicodedata
from pathlib import Path

HERE = Path(__file__).resolve().parent
INDEX = HERE / "index.toml"
SOURCES = HERE / "extensions" / "sources"
PACKAGES = HERE / "extensions" / "packages"
OPENEDIT = HERE.parent / "openedit"

# What can't be in a username, as OpenEdit has it: it's a folder's name and
# part of a file's.
UNFIT = set('/\\:*?"<>|@')


def folder(id: str) -> Path:
    """Where extension `id`'s source is kept."""
    author, name = id.split("/", 1)
    return SOURCES / author[0].lower() / author / name


def package_path(id: str) -> Path:
    """Where extension `id`'s package is kept."""
    author, name = id.split("/", 1)
    return PACKAGES / author[0].lower() / author / f"{name}.oext"


def id_problem(id: str) -> str | None:
    """Why `id` isn't an author's username and an extension's name."""
    author, slash, name = id.partition("/")
    if not slash:
        return f'{id!r} isn\'t an id: an author\'s username and a name, as "ZebraMan17/time"'
    if (
        not author
        or author.startswith(".")
        or any(c in UNFIT or c.isspace() or unicodedata.category(c) == "Cc" for c in author)
    ):
        return (
            f"{author!r} isn't a username: it can't start with a dot, "
            'or have spaces or any of / \\ : * ? " < > | @'
        )
    if unicodedata.normalize("NFC", author) != author:
        # macOS would keep it in another form, and it wouldn't be found.
        return f"{author!r} isn't in Unicode's composed form (NFC)"
    if not re.fullmatch(r"[a-z0-9-]+", name):
        return f"{name!r} isn't a name for {author}'s extension: lowercase letters, digits and dashes"
    return None


def short_name(name: str) -> str:
    """A name as OpenEdit shows it: first name and last initial, "Zebra M."."""
    words = re.sub(r"<.*>", "", name).split()
    if len(words) < 2:
        return " ".join(words)
    return f"{words[0]} {words[-1][0].upper()}."


def oext() -> list[str]:
    """How to run oext: installed, or from OpenEdit's repository."""
    if shutil.which("oext"):
        return ["oext"]
    manifest = OPENEDIT / "crates/openedit-package/Cargo.toml"
    if not manifest.exists():
        sys.exit("pack.py: oext isn't installed, and OpenEdit isn't checked out beside this")
    return ["cargo", "run", "--quiet", "--manifest-path", str(manifest), "--bin", "oext", "--"]


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def pack(id: str) -> None:
    if problem := id_problem(id):
        sys.exit(f"pack.py: {problem}")
    source = folder(id)
    name = id.split("/", 1)[1]
    package = tomllib.loads((source / "Cargo.toml").read_text())["package"]
    title = package.get("metadata", {}).get("openedit", {}).get("name", name)
    subprocess.run(
        ["cargo", "build", "--release", "--locked", "--target", "wasm32-wasip2"],
        cwd=source,
        check=True,
    )
    module = source / "target/wasm32-wasip2/release" / f"{package['name']}.wasm"
    out = package_path(id)
    out.parent.mkdir(parents=True, exist_ok=True)
    command = oext() + [
        "pack", str(module), "-o", str(out),
        "--name", title,
        "--version", package["version"],
    ]
    if "description" in package:
        command += ["--description", package["description"]]
    if package.get("authors"):
        # First name and last initial, never a full name or an email.
        command += ["--author", short_name(package["authors"][0])]
    icon = source / "icon.png"
    if icon.exists():
        command += ["--icon", str(icon)]
    subprocess.run(command, check=True)
    update_entry(id, version=package["version"], sha=sha256(out))
    print(f"Packed {out.relative_to(HERE)}, version {package['version']}")


def update_entry(id: str, version: str, sha: str) -> None:
    """Sets the version and sha256 of `id`'s entry in index.toml, leaving
    the rest of the file as it is."""
    text = INDEX.read_text()
    entries = re.split(r"(?m)^(?=\[\[extension\]\])", text)
    for i, entry in enumerate(entries):
        if re.search(rf'(?m)^id\s*=\s*"{re.escape(id)}"', entry):
            entry = re.sub(r'(?m)^version\s*=\s*".*?"', f'version = "{version}"', entry)
            entry = re.sub(r'(?m)^sha256\s*=\s*".*?"', f'sha256 = "{sha}"', entry)
            entries[i] = entry
            INDEX.write_text("".join(entries))
            return
    sys.exit(f"pack.py: index.toml has no entry for {id}: add one, then pack it again")


def registered() -> list[str]:
    """The ids of the extensions with sources here, by their folders."""
    return sorted(
        f"{source.parent.name}/{source.name}"
        for source in SOURCES.glob("*/*/*")
        if (source / "Cargo.toml").exists()
    )


def visible(folder: Path) -> list[Path]:
    """What's in `folder`, leaving out what the system keeps there, such as
    .DS_Store."""
    return sorted(p for p in folder.iterdir() if not p.name.startswith("."))


def layout_problems() -> list[str]:
    """What's out of place in sources/ and packages/: each holds only
    folders of first letters, which hold only folders of authors whose
    usernames start with them; an author's holds only their extensions,
    each in a folder of its own in sources/, as one package in packages/."""
    wrong = []
    for tree, kind in ((SOURCES, "folder"), (PACKAGES, "package")):
        if not tree.exists():
            continue
        for letter in visible(tree):
            where = letter.relative_to(HERE)
            if not letter.is_dir():
                wrong.append(f"{where} should be in a folder of its own")
                continue
            for author in visible(letter):
                where = author.relative_to(HERE)
                if not author.is_dir():
                    wrong.append(f"{where} should be in an author's folder")
                    continue
                if author.name[0].lower() != letter.name:
                    wrong.append(f"{where} should be in {author.name[0].lower()}/")
                for thing in visible(author):
                    where = thing.relative_to(HERE)
                    if kind == "folder" and not thing.is_dir():
                        wrong.append(f"{where} should be in an extension's folder")
                    elif kind == "folder" and not (thing / "Cargo.toml").exists():
                        wrong.append(f"{where} has no Cargo.toml, so it isn't an extension")
                    elif kind == "package" and not (thing.is_file() and thing.suffix == ".oext"):
                        wrong.append(f"{where} isn't a package")
    return wrong


def check() -> None:
    listings = tomllib.loads(INDEX.read_text()).get("extension", [])
    wrong = layout_problems()
    seen = {}
    for listing in listings:
        id = listing["id"]
        if problem := id_problem(id):
            wrong.append(problem)
            continue
        # ZebraMan17 and zebraman17 are one author, as on most file systems.
        key = id.lower()
        if key in seen:
            wrong.append(f"{id} is listed twice" + (f", as {seen[key]}" if seen[key] != id else ""))
        seen[key] = id
        here = folder(id)
        expected = {
            "package": package_path(id).relative_to(HERE).as_posix(),
            "icon": (here / "icon.png").relative_to(HERE).as_posix(),
        }
        if not (here / "Cargo.toml").exists():
            wrong.append(f"{id}: its source isn't in {here.relative_to(HERE)}")
        if not (here / "Cargo.lock").exists():
            wrong.append(f"{id}: it has no Cargo.lock")
        if listing["package"] != expected["package"]:
            wrong.append(f"{id}: its package should be {expected['package']}")
        elif not (HERE / expected["package"]).exists():
            wrong.append(f"{id}: there's no {expected['package']}; pack it")
        elif sha256(HERE / expected["package"]) != listing["sha256"]:
            wrong.append(f"{id}: {expected['package']} doesn't hash to its sha256; pack it again")
        author = listing.get("author")
        if author is not None and author != short_name(author):
            wrong.append(f"{id}: its author should be {short_name(author)!r}, not a full name")
        if not isinstance(listing.get("verified", False), bool):
            wrong.append(f"{id}: verified is true or false")
        icon = listing.get("icon")
        if icon is not None:
            if icon != expected["icon"]:
                wrong.append(f"{id}: its icon should be {expected['icon']}")
            elif not (HERE / icon).exists():
                wrong.append(f"{id}: there's no {icon}")
            elif (HERE / icon).read_bytes()[:8] != b"\x89PNG\r\n\x1a\n":
                wrong.append(f"{id}: {icon} isn't a PNG")
    for id in registered():
        if id.lower() not in seen:
            wrong.append(f"{id} has its source here, but isn't in index.toml")
    listed = {package_path(id) for id in seen.values()}
    for package in sorted(PACKAGES.glob("*/*/*.oext")):
        if package not in listed:
            wrong.append(f"{package.relative_to(HERE)} isn't any listed extension's package")
    for problem in wrong:
        print(problem)
    if wrong:
        sys.exit(1)
    print(f"index.toml: {len(listings)} extensions, all where and as listed")


def main() -> None:
    match sys.argv[1:]:
        case ["--check"]:
            check()
        case ["--all"]:
            for id in registered():
                pack(id)
            check()
        case [id] if not id.startswith("-"):
            pack(id)
            check()
        case _:
            sys.exit(__doc__)


if __name__ == "__main__":
    main()
