# Wii Native — download

The launcher for Wii games that run natively on a PC (no emulator), packed and released by
GitHub Actions so you can download it without signing in.

## Download

**[WiiNative.zip — latest release](../../releases/latest/download/WiiNative.zip)**

Unzip it and double-click `WiiNative\WiiNative.bat`. Windows 10/11 needs nothing else.

## What it does

- Lists 34 Wii games that have a native PC port (static recompilation or decompiled), good
  ones first, and installs each project's latest Windows release from GitHub for you.
- Playtime, XP and levels, eight medals, an autosaving profile, per-session save backups
  with one-click restore.
- The whole Wii library from GameDB-Wii behind a checkbox — every title has a row.

You need your own disc image of each game: the launcher contains no game data.

## How this repo works

- `launcher/`, `catalog.json`, `data/wii-titles.json` — the launcher, same as the source repo.
- `.github/workflows/release.yml` — on every push: runs the tests (`tests/`), checks every
  script parses, checks every catalog download still exists, zips `WiiNative.zip` and
  attaches it to the rolling `latest` release.

MIT licensed — see [LICENSE](LICENSE). Game projects keep their own licences (mostly GPL-3.0).
Not affiliated with or endorsed by Nintendo.
