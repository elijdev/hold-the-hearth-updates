# Three Fires Left updates

The game was called Hold the Hearth before, which is why this repository has that name.

The Three Fires Left Android app downloads new versions of the game from here. Nothing in this repository is edited by hand: `tools/publish.mjs` in the game's source writes it.

- `latest.json`: the newest version, with the hash and size of every file, signed.
- `files/`: the game files, each named after its SHA-256 hash.

A push to the default branch sends the version to players.

`little-thaw/` holds the same for the second game, Little Thaw. The two apps use different keys and never read each other's files.

## Licences

Models and animations: KayKit packs by Kay Lousberg (CC0). three.js (MIT). Grenze, Grenze Gotisch and Alegreya Sans fonts (SIL Open Font License). Music instruments: MuseScore General (MIT). The licence texts are among the files. Little Thaw also uses the Averia Serif Libre font (SIL Open Font License).
