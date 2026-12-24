# OpenEdit extensions

The catalog OpenEdit's marketplace reads, under Settings → Marketplace,
and the extensions in it, with their sources.

```
index.toml                          the catalog: one [[extension]] entry each
pack.py                             builds packages from sources, and checks it all
extensions/
  sources/                          what authors write
    p/                              usernames starting with p, lowercased
      peterhenryd/                  an author's username, as it's written
        emacs-keys/                 one of their extensions, by its name
          src/  Cargo.toml  Cargo.lock
          icon.png                  its icon, if it has one
          …                         anything else of its own, such as what
                                    draws its icon
  packages/                         what's built from them, in the same places
    p/
      peterhenryd/
        emacs-keys.oext             what OpenEdit downloads
```

An extension's id is its author's username and its name:
`peterhenryd/emacs-keys`. Its source is in
`extensions/sources/p/peterhenryd/emacs-keys/`, its package is
`extensions/packages/p/peterhenryd/emacs-keys.oext`, and it's installed as
`emacs-keys@peterhenryd.oext`, so two authors can each have an extension of
the same name.

- A username is any text that can be a folder's name: no spaces, none of
  `/ \ : * ? " < > | @`, not starting with a dot, and in Unicode's composed
  form (NFC). Its first letter's folder is that letter lowercased, `ž/` for
  `Žofia`, `日/` for `日本`; a new one is made for each new first letter.
- Usernames are told apart ignoring case, as macOS and Windows tell
  folders apart: `ZebraMan17` and `zebraman17` are one author, in `z/`.
- A name is lowercase letters, digits and dashes.
- Everything in `sources/` is in a folder of its own: a letter's holds
  only authors', an author's only their extensions', and each extension's
  holds everything of its own. Nothing is shared between them.

| | |
|---|---|
| [peterhenryd/emacs-keys](extensions/sources/p/peterhenryd/emacs-keys) | ⌃A, ⌃E, ⌃K and the rest on macOS. All TOML: see its `config.toml`. |
| [peterhenryd/markdown-lists](extensions/sources/p/peterhenryd/markdown-lists) | Continues lists as you press Enter in Markdown. A hook, in Rust. |

## Writing an extension

An extension is a WebAssembly component with a `main`, written against
`openedit-std`, OpenEdit's library for extensions. Each here is a crate of
its own, with its own `Cargo.lock`, that finds `openedit-std` in OpenEdit's
repository, checked out beside this one:

```
Repositories/
  openedit/
  openedit-extensions/
```

Its `Cargo.toml` says what OpenEdit shows: the `version`, `description`
and first of the `authors`, and the name, under `[package.metadata.openedit]`.

In its folder, `cargo test` runs its tests on your computer, and
`cargo build --release --target wasm32-wasip2` builds it for OpenEdit
(`rustup target add wasm32-wasip2`, once).

## Publishing it

1. Put its source in its folder in `extensions/sources/`, and add an
   `[[extension]]` entry to `index.toml`; `version` and `sha256` are
   filled in for you.
2. `python3 pack.py <username>/<name>` builds its package from its source,
   with its icon, into `extensions/packages/`, and puts its version and
   SHA-256 in its entry. It needs
   OpenEdit's `oext`, installed (`cargo install --path crates/openedit-package`
   in OpenEdit's repository) or run from the checkout beside this one.
3. `python3 pack.py --check` checks it all: each extension's source and
   package are where its id says, with a `Cargo.lock`, each package
   hashes to its entry's `sha256`, nothing's there that isn't listed, and
   nothing's loose outside an extension's folder.
4. Open a pull request, with the source, the package and the entry
   together.

Authors are named by first name and last initial, `Peter D.`, in the
catalog and in packages alike: never a full name. `pack.py` shortens the
name from `Cargo.toml` as it packs, and `--check` holds the catalog to it.

An entry with `verified = true` has had its source read by those who keep
this catalog, and OpenEdit shows it with a Verified badge.

OpenEdit installs a package only if it hashes to its entry's `sha256`, so
an update is a new package and a new hash, together. A package holds only
WebAssembly, which runs sandboxed; OpenEdit compiles it once installed.

## Trying the catalog locally

Point OpenEdit at this checkout in `~/.config/openedit/settings.toml`,
then open the Marketplace:

```toml
[marketplace]
catalog = "file:///path/to/openedit-extensions/index.toml"
```
