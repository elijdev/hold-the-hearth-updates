# Three Fires Left updates

The game was called Hold the Hearth before, which is why this repository has that name.

The Three Fires Left Android app downloads new versions of the game from here. Nothing in this repository is edited by hand: `tools/publish.mjs` in the game's source writes it.

- `latest.json`: the newest version, with the hash and size of every file, signed.
- `files/`: the game files, each named after its SHA-256 hash.

A push to the default branch sends the version to players.

## Licences

Models and animations: KayKit packs by Kay Lousberg (CC0). three.js (MIT). Grenze Gotisch and Alegreya Sans fonts (SIL Open Font License). Music instruments: MuseScore General (MIT). The licence texts are among the files.
