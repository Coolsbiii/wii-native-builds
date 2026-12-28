# Wii Native

Wii games that run on a PC natively — no emulator. The game's own PowerPC code is
recompiled (or decompiled) into a Windows program; the launcher below keeps them in one
library: pick a game, press Install, press Play.

**Download the launcher, no sign-in:**
[WiiNative.zip](https://github.com/Coolsbiii/wii-native-builds/releases/latest/download/WiiNative.zip) —
built and tested by CI on every push. Unzip it and run `WiiNative\WiiNative.bat`.

Every entry in `catalog.json` is a real, public project. Nothing here contains game data:
you bring your own disc image, and the game asks for it on its first start. (Star Wars
Battlefront III is the one exception: it was never released, so its download carries the
unfinished game itself.)

## Run it

1. Get the repo (or the zip above) onto your PC.
2. Double-click `launcher\WiiNative.bat` (in the zip: `WiiNative\WiiNative.bat`).
3. Pick a game, press **Install** (it downloads that project's latest Windows release from
   GitHub into `%LOCALAPPDATA%\WiiNative\games\<id>`), then **Play**.

The window has a filter box (type to narrow the list), an **Installed only** switch (just
the games on this PC), **Play**, **Install**, **Folder**
(the game's folder), **Project page**, **Backups**, **Check updates** (asks GitHub for each
installed game's latest release and flags the ones that moved) and **Remove** (deletes the
game's folder after a Yes/No). Click a column header to sort by name, year or status.
Double-clicking a ready game plays it; several games can run at once and each one's
playtime is booked when its own window closes. The window remembers its size, the
whole-library switch and the game you had picked. Dark bench look, Play in the accent
colour. No install step for the launcher itself: Windows 10/11 already has the PowerShell
it runs on, and `WiiNative.bat` starts it with `-ExecutionPolicy Bypass`.

## The games

| Game | Year | Engine | Project | Installs as |
| --- | --- | --- | --- | --- |
| Super Mario Galaxy | 2007 | decomp (Petari) | [keepvaibin/nebula](https://github.com/keepvaibin/nebula) | its own Setup |
| Wii Sports / Wii Play / Wii Sports Resort | 2006 | static recompilation | [Qilin1066/WiiSports-WiiPlay--QilinRecomp](https://github.com/Qilin1066/WiiSports-WiiPlay--QilinRecomp) | zip |
| Mario & Sonic at the London 2012 Olympic Games | 2011 | static recompilation | [ScourgeLDK/London2012-Recompiled](https://github.com/ScourgeLDK/London2012-Recompiled) | zip |
| MadWorld | 2009 | static recompilation | [Taktloss/MadWorldRecomp](https://github.com/Taktloss/MadWorldRecomp) | zip |
| Super Smash Bros. Brawl | 2008 | static recompilation | [josiahg2502-glitch/BrawlRecompiled](https://github.com/josiahg2502-glitch/BrawlRecompiled) | zip |
| New Super Mario Bros. Wii | 2009 | static recompilation | [WitherBlitz/NSMB-Wii-Recompilation](https://github.com/WitherBlitz/NSMB-Wii-Recompilation) | zip |
| Super Paper Mario | 2007 | static recompilation | [josiahg2502-glitch/NewSuperPaperBros](https://github.com/josiahg2502-glitch/NewSuperPaperBros) | zip |
| Punch-Out!! | 2009 | static recompilation | [Qilin1066/PunchOutWii--QilinRecomp](https://github.com/Qilin1066/PunchOutWii--QilinRecomp) | zip |
| Rhythm Heaven Fever (Beat the Beat) | 2011 | static recompilation | [Qilin1066/RhythmHeavenFever--QilinRecomp](https://github.com/Qilin1066/RhythmHeavenFever--QilinRecomp) | zip |
| Metroid Prime 3: Corruption | 2007 | static recompilation | [bonllavier/Corruption_3-PC](https://github.com/bonllavier/Corruption_3-PC) | zip |
| Dead Space: Extraction | 2009 | static recompilation | [Piscacho/Dead-Space-Extraction-PC](https://github.com/Piscacho/Dead-Space-Extraction-PC) | zip |
| The House of the Dead: Overkill | 2009 | static recompilation | [darkuni/house-of-the-dead-overkill-recomp](https://github.com/darkuni/house-of-the-dead-overkill-recomp) | zip |
| The Last Story | 2011 | static recompilation | [mjuarbe23/The-Last-Story-Recomp](https://github.com/mjuarbe23/The-Last-Story-Recomp) | zip |
| The Conduit | 2009 | static recompilation | [VictorMarcinschi/the-conduit-recomp](https://github.com/VictorMarcinschi/the-conduit-recomp) | zip |
| Pokémon Battle Revolution | 2007 | static recompilation | [wk0t/pbr-pc-port](https://github.com/wk0t/pbr-pc-port) | zip |
| Crash of the Titans | 2007 | static recompilation | [jaylikesbunda/CrashoftheTitans-Wiicomp](https://github.com/jaylikesbunda/CrashoftheTitans-Wiicomp) | its own Setup |
| Sonic and the Secret Rings | 2007 | static recompilation | [yunophilia/SecretRingsRecomp](https://github.com/yunophilia/SecretRingsRecomp) | project page |
| The Sims 2: Castaway | 2007 | static recompilation | [notsaggs/Castaways-Recompiled](https://github.com/notsaggs/Castaways-Recompiled) | its own launcher |
| Martian Panic | 2009 | static recompilation | [darkuni/martian-panic-recomp](https://github.com/darkuni/martian-panic-recomp) | zip |
| Star Wars: The Force Unleashed II | 2010 | static recompilation | [philippberk3l-ops/tfu2-wii-pc-port](https://github.com/philippberk3l-ops/tfu2-wii-pc-port) | zip |
| Star Wars: The Clone Wars -- Lightsaber Duels | 2008 | static recompilation | [philippberk3l-ops/lightsaber-duels-pc-port](https://github.com/philippberk3l-ops/lightsaber-duels-pc-port) | zip |
| Super Mario Galaxy 2 | 2010 | wii-recomp | [SirWinstonChurchillTheFirst/super-mario-galaxy-2-native](https://github.com/SirWinstonChurchillTheFirst/super-mario-galaxy-2-native) | project page |
| Mario Party 9 | 2012 | wii-recomp | [SirWinstonChurchillTheFirst/mario-party-9-native](https://github.com/SirWinstonChurchillTheFirst/mario-party-9-native) | project page |
| Sonic and the Black Knight | 2009 | static recompilation | [yunophilia/BlackKnightRecomp](https://github.com/yunophilia/BlackKnightRecomp) | zip |
| Sonic Colours | 2010 | static recompilation | [VoltTMC/SonicColorsRecomp](https://github.com/VoltTMC/SonicColorsRecomp) | its own Setup |
| Sonic Riders: Zero Gravity | 2008 | static recompilation | [KnivesDevilish/SR-Source](https://github.com/KnivesDevilish/SR-Source) | zip |
| PokéPark 2: Wonders Beyond | 2011 | static recompilation | [eliasm4r/WondersBeyondRecomp](https://github.com/eliasm4r/WondersBeyondRecomp) | zip (Setup.exe inside) |
| Silent Hill: Shattered Memories | 2009 | static recompilation | [VictorMarcinschi/ShatteredMemories](https://github.com/VictorMarcinschi/ShatteredMemories) | zip |
| Kirby's Return to Dream Land | 2011 | static recompilation | [ExpansionPak/Dreambound](https://github.com/ExpansionPak/Dreambound) | zip |
| Wii Party | 2010 | static recompilation | [arelkair/wiiparty-recomp](https://github.com/arelkair/wiiparty-recomp) | zip |
| Geometry Wars: Galaxies | 2007 | static recompilation | [darkuni/geometry-wars-wii-recomp](https://github.com/darkuni/geometry-wars-wii-recomp) | zip |
| TARGET: Terror | 2009 | static recompilation | [darkuni/target-terror-wii-recomp](https://github.com/darkuni/target-terror-wii-recomp) | zip |
| PokePark Wii: Pikachu's Adventure | 2009 | static recompilation | [MildRain479/PokePark-Wiicompiled](https://github.com/MildRain479/PokePark-Wiicompiled) | zip |
| Resident Evil: The Darkside Chronicles | 2009 | static recompilation | [darkuni/resident-evil-darkside-chronicles-recomp](https://github.com/darkuni/resident-evil-darkside-chronicles-recomp) | zip |
| Mario Sports Mix | 2010 | wii-recomp | [Coolsbiii/mario-sports-mix-pc](https://github.com/Coolsbiii/mario-sports-mix-pc) | project page (built from your disc) |
| Star Wars Battlefront III | 2008 | static recompilation | [xbenjames/SWBF3-PC](https://github.com/xbenjames/SWBF3-PC) | zip (no disc needed) |
| Harvest Moon: Animal Parade | 2009 | static recompilation | [RodoLy/HarvestMoonAnimalParadeRecomp](https://github.com/RodoLy/HarvestMoonAnimalParadeRecomp) | zip |
| Muramasa: The Demon Blade | 2009 | static recompilation | [cyberbad/Murarecomp](https://github.com/cyberbad/Murarecomp) | zip |
| Zangeki no Reginleiv | 2010 | static recompilation | [LUCKYnWILD/Zangeki-no-Reginleiv-ReSlashed](https://github.com/LUCKYnWILD/Zangeki-no-Reginleiv-ReSlashed) | zip |
| Final Fantasy IV: The After Years | 2009 | static recompilation | [ff4tay-pixel/ff4tay-recomp](https://github.com/ff4tay-pixel/ff4tay-recomp) | zip |

## Profile, medals and the whole library

- **XP and levels**: one XP a minute of playtime, plus 25 the first time a game is booted.
  Level 1 at 0 XP, every level after costs 100 more than the last (level 2 at 100, 3 at 300,
  4 at 600 ...).
- **Playtime**: while a game runs the launcher counts; when its window closes it books the
  session, writes `profile.json` (the autosave) and copies the game's save folders into
  `backups\<id>\<stamp>` (latest 5 kept). Several games can run at once — each has its own
  session and its own booking.
- **Medals**: First Step (play once), Shelf Builder (install one), Five-Timer (five games
  played), One Hour In, Marathoner (ten hours), Collector (ten installed), Level Five,
  Level Ten. Each pops when earned and is kept in the profile.
- **Backups**: the Backups button lists every save backup of the picked game; Restore puts
  one back and keeps the saves you had as a new backup first.
- **The whole Wii library**: the checkbox loads `data/wii-titles.json` (every Wii title
  GameDB-Wii knows) into the list behind the catalog's ports, filterable like the rest.
  Titles without a native port say so, A to Z; the ports come first.
- **Profile window**: the Profile button opens the full page: level and XP bar, the medal
  list, and your playtime per game.

## How it works

| Path | What it is |
| --- | --- |
| `catalog.json` | The library: id, title, engine, repo, the Windows asset pattern to fetch (`exclude` leaves an add-on out), the exe to run after unpacking, what the game needs |
| `data/wii-titles.json` | Every Wii title and serial, from [GameDB-Wii](https://github.com/niemasd/GameDB-Wii) (GPL-3.0) — what the "Whole Wii library" checkbox reads |
| `launcher/core.ps1` | The logic: read and validate the catalog, pick the right asset out of a GitHub release, find the game's exe, decide whether it's installed, remember which release it came from, spot an update, profile/XP/medals, save backups, settings, the library count |
| `launcher/WiiNative.ps1` | The window: filter box, library list (click a header to sort), details, Play / Install / Folder / Project page / Backups / Check updates / Remove, streamed download, playtime ticker for every game running |
| `launcher/dialogs.ps1` | The profile page (level, XP bar, medals, per-game playtime) and the backups dialog |
| `launcher/WiiNative.bat` | Double-click entry point |
| `tests/test-core.ps1` | No network: catalog checks, asset picker, installed-state, profile, backups |
| `tests/test-live.ps1` | Against GitHub: every downloadable game's asset pattern still matches its latest release |
| `.github/workflows/release.yml` | On every push: runs both test scripts, checks the scripts parse, starts the launcher headless (`-SelfTest`), zips `WiiNative.zip` and attaches it to the rolling `latest` release |

Installs go to `%LOCALAPPDATA%\WiiNative\games\<id>`; downloads are cached in
`%LOCALAPPDATA%\WiiNative\cache\<id>`. Each install leaves a `.release` file holding its
release tag, which is what Check updates compares against. Set `WII_NATIVE_ROOT` to move
the whole library. `GH_TOKEN`, if set, is sent with the GitHub API calls (60 requests an
hour without one is plenty for one person).

## Adding a game

Add an entry to `catalog.json`:

- `kind: "zip"` — the release ships a Windows zip; `asset` is a wildcard that matches it
  (for example `*-windows-x64.zip`), `exe` is the program inside it (`NSMBW.exe`).
- `kind: "installer"` — the project has its own installer exe (`Nebula-Setup.exe`); the
  launcher downloads it and runs it.
- `kind: "page"` — no direct download yet; the button opens the project's GitHub page.

If a release ships an add-on that also matches `asset`, add `"exclude"` with a wildcard to
leave it out (Metroid Prime 3 excludes `*Trilogy*`). Then run `./tests/test-core.ps1` and
`./tests/test-live.ps1` and push — the workflow tests and re-releases.

## Credits and legal

Each game is the work of the project linked in the table, under its own licence (most are
GPL-3.0). This launcher only finds, downloads and starts them; it contains no game code or
data. "Wii", "Nintendo" and each game's name are trademarks of their owners. Not
affiliated with or endorsed by Nintendo.

MIT licensed — see [LICENSE](LICENSE).
