# OpenEdit extensions

The catalog OpenEdit's marketplace reads: `index.toml`, and the packages
and icons it points to. OpenEdit lists what's here under Settings →
Marketplace.

## Publishing an extension

1. Build its package with `oext`, which comes with OpenEdit
   (`cargo install --path crates/openedit-package` in its repository):

   ```sh
   oext pack mine.wasm -o packages/<id>.oext \
       --name "Mine" --version 1.0.0 --description "What it does" \
       --author "You" --icon icon.png
   ```

2. Add its icon, if it has one, as `icons/<id>.png`.
3. Add an `[[extension]]` entry to `index.toml`, with the package's
   SHA-256 from `shasum -a 256 packages/<id>.oext`.
4. Open a pull request.

OpenEdit installs a package only if it hashes to its entry's `sha256`, so
an update is a new package and a new hash, together.

`id` is the file it's installed as, `<id>.oext`: lowercase letters,
digits and dashes. Each id appears once. `package` and `icon` are paths
relative to `index.toml`, or full URLs.

## Trying a catalog locally

Point OpenEdit at a copy on disk in `~/.config/openedit/settings.toml`,
then open the Marketplace:

```toml
[marketplace]
catalog = "file:///path/to/openedit-extensions/index.toml"
```
