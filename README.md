# ForeverAuras HUDs

Combat HUDs for WoW Forever, shared as import strings for the
[ForeverAuras](https://github.com/neroxrw/foreverauras) addon. Each class has
its own folder.

| Class | Specs | Details |
|---|---|---|
| Warrior | [All specs, one string](warrior/import.txt): Fury, Protection | [warrior/README.md](warrior/README.md) |

![Warrior HUD, Fury in combat](warrior/screenshots/fury-in-combat.png)

## Installing a HUD

1. Open the class's `import.txt` and copy its whole contents. On GitHub, use the
   "Copy raw file" button.
2. In game, type `/fa`, click **Import** and paste.
3. If you're updating, delete the old group in `/fa` first, so you don't end up
   with two copies.
4. Type `/reload`. Some icons only appear after a reload.

One string holds every spec of a class. Only the HUD for your current spec
shows.

## Wago description

[warrior/WAGO.md](warrior/WAGO.md) is the description to paste when posting the Warrior HUD on wago.io.

## For maintainers

[docs/knowledge-base.md](docs/knowledge-base.md) covers how the strings are built, how ForeverAuras behaves
on this client, what is confirmed and what is still open.

## License

[MIT](LICENSE): free to use, copy, modify, fork and share.

What changed: [CHANGELOG.md](CHANGELOG.md). How it's built and what was learned: [docs/knowledge-base.md](docs/knowledge-base.md).
