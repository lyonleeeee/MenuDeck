# menudeck

Command-line installer for [MenuDeck](https://github.com/lyonleeeee/MenuDeck) — a macOS 13+ menu bar app that shows all running apps as a deck of cards on one hotkey (⌥⌘M by default).

The package ships the prebuilt universal binary (arm64 + x86_64), so no Xcode is needed.

## Usage

```bash
npx menudeck
```

This installs `MenuDeck.app` into `/Applications` (or `~/Applications` if `/Applications` is not writable) and launches it.

```bash
npx menudeck --no-open            # install without launching
npx menudeck --force              # replace an existing MenuDeck.app
npx menudeck --dir ~/Applications # install into another folder
npx menudeck uninstall            # remove MenuDeck.app from /Applications
```

MenuDeck is ad-hoc signed and not notarized. The installer clears the quarantine flag for you; when installing from the GitHub release zip manually, macOS may ask once via System Settings → Privacy & Security → Open Anyway.

## Links

- Source & docs: <https://github.com/lyonleeeee/MenuDeck>
- License: MIT
