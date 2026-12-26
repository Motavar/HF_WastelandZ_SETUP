# Wasteland-Z — Releases

What to run, what each release needed, and how to move between them.

**The mod updates itself.** Reforger downloads it from the Workshop every time your
server starts, so you are always on the current release and there is nothing to
install. **The gateway is the part you host**, and it is the part that can fall
behind. That is what this file is for.

---

## What you should be running right now

| | Version | Where |
|---|---|---|
| **Mod** | **1.0.23 or newer** | Workshop — automatic, nothing to do |
| **Gateway** | **1.0.0** | `gateway-1.0.0/` in this repo |
| **Game server** | **Arma Reforger 1.9.0.42** or newer | SteamCMD |

Check your gateway by looking at the version line at the top of what it prints on start:

```
  WastelandZ Gateway v1.0.0
```

Servers on `STORAGE_MODE LOCAL` save to local files and run no gateway.

## Version history

Newest first. "Gateway" is the minimum that release needs.

| Date | Mod | Gateway | What it needed from you |
|---|---|---|---|
| 2026-12-26 | **1.0.23** | 1.0.0 | **Nothing to install: update the mod.** Same gateway, same database. Back up your `hf_wastelandz` profile folder first. The Occupation switches on by itself; see below. |
| 2026-11-28 | **1.0.22** | **1.0.0** | **Database upgrade. BACK UP YOUR DATABASE FIRST.** Upgrade the gateway to 1.0.0; it upgrades the database itself on its first start. You run no SQL. See below. |
| 2026-11-05 | **1.0.21** | 0.9.6 | **Arma Reforger 1.9.** Update the mod. Same gateway, same database. See below. |
| 2026-10-20 | **1.0.20** | 0.9.6 | **Nothing — update the mod.** Same gateway, same database. Adds `STORAGE_MODE LOCAL` (run without the gateway, optional); see below. |
| 2026-09-20 | **1.0.19** | 0.9.6 | **Nothing — update the mod.** Same gateway, same database. Fixes base building for normal players; see below. |
| 2026-09-20 | **1.0.18** | **0.9.6** | **Database upgrade.** Back up first. The gateway migrates itself; you run no SQL. |

---

## 2026-12-26 — Mod 1.0.23: Occupation

**Mod only.** The gateway stays at 1.0.0 and the database is not changed. Servers on
local files (`STORAGE_MODE LOCAL`) only need a restart too.

**What you do:** back up your `hf_wastelandz` profile folder, then restart the server.
The new mod writes new files into that folder on its first start.

What to know:

- **The Occupation switches on unless you switch it off.** An AI army, the Occupiers,
  holds the towns and fights back in waves. To keep it off, put `ESCALATION_ENABLED 0`
  in `HFWastelandZ_server.conf` before the start, or switch it off in F8.
- **A map with no `team_bases.txt` starts the war by itself.** The Blue, Red and Occupiers
  bases go on automatic spots. Move them later in F8 > BASES.
- **Dying costs more.** A player drops all the money they carry plus 10% of their bank.
  To leave the bank alone, put `DEATH_BANK_DROP_PERCENT 0` in `HFWastelandZ_server.conf`.
- **The server starts at 08:00 in clear weather.** To keep your scenario's time and
  weather, put `TIME_WEATHER_START SCENARIO` in `HFWastelandZ_server.conf`.
- **New missions and events are added, yours are kept.** A file you already have is never
  overwritten. Your random mission pool (`missions/active_pool.json`) is not changed.
- **The town tiers file is upgraded.** The old one is kept beside it as `.v1_backup`.
- **Held towns can be lost.** Another side can take a town, and the Occupiers send a force
  to retake a town as soon as it is captured. F8 > MISSIONS has the switches.
- **Town owners are saved for each map,** in that map's config folder.
- **Rounds:** F8 > MISSIONS > Director sets how many Occupiers a round has, the minutes of
  the final mission and the win pay. Lower them for a small server.
- **A new server starts in the WASTELAND-Z game mode,** which is the Occupation with food and
  water on. F8 > SERVER > Game mode shows the running mode and switches modes.
- **Starting values for new servers changed.** Examples: a helicopter costs $5,000, the
  garage is free, a random spawn drops by parachute, stamina is on, a game day lasts two
  hours. A server that already has its settings file keeps every value it has.

Known issues: enemy helicopters fly low and some still crash; the final mission is hard
for one or two players; on a controller a player cannot yet grab or let go of the
extraction rope; the new screens have had little testing with a controller.

**Optional extra:** [`project-dark-reinz/`](project-dark-reinz) holds creature missions
for the New York New York map. It is not part of the mod.

---

## 2026-11-28 — Mod 1.0.22, with gateway 1.0.0

**BACK UP YOUR DATABASE FIRST.** Gateway 1.0.0 changes the database on its first
start. After that, gateway 0.9.6 cannot use the database unless a backup from
before the upgrade is restored.

**What you do:** follow the steps on the setup site, in order:
**[Upgrade the gateway to 1.0.0, step by step](https://motavar.github.io/HF_WastelandZ_SETUP/#upgrade-steps)**.
They are on the **Upgrade the Mod + Gateway** tab, for Windows and Linux, and
that page is the only place the steps are written. They start with the backup
and include the download link for the gateway 1.0.0 kit.

On its first start gateway 1.0.0 asks nothing. It upgrades the database, checks
the result and prints `READY` or `NOT READY`. On `NOT READY` it does not serve
and prints why and what to do.

What to know:

- **Until the gateway is 1.0.0, nothing is saved.** On a server that uses the
  gateway, the new mod saves nothing and loads nothing on an older gateway. The
  server keeps running. Players see a message that the gateway must be upgraded,
  and admins also see what to do.
- **Servers on `STORAGE_MODE LOCAL` are not affected.** They have no gateway. For
  them this release is a restart.
- **Gateway 1.0.0 upgrades a database that gateway 0.9.6 has used.** On an older
  database it changes nothing and tells you to install 0.9.6 first.
- **The gateway saves its own copy of the database first**, into a `backups`
  folder inside the gateway folder, when the drive has free space of at least
  three times the database's size plus 1 GB. With less space it says so and
  upgrades without a copy. Your own backup is then the only way back.
- **What the upgrade does to the database:** every gateway table gets the same
  text setting (`utf8mb4_unicode_ci`); two new tables, `ranked_values` and
  `ranked_last_batch`, hold the leaderboards; the old stats are added up into
  them (all time, each year, each month; single days are not carried over); gear
  that was only in the old `players.inventory` column is copied to `player_data`.
  Only when every check passes, the replaced columns and tables are removed:
  `players.weapon`, `players.inventory`, `player_stats_daily`, and `hf_bases` and
  `hf_base_access` if they are empty.
- **New server?** Do not load `setup_database.sql` yourself. Leave the database
  empty; the gateway creates the tables on its first start.
- The start option `--allow-destructive` is gone. The gateway no longer uses the
  `mysqldump` program for its own copy.

---

## 2026-11-05 — Mod 1.0.21, for Arma Reforger 1.9

**What you do: restart.** The server updates the game and the mod on start. Gateway
stays on **0.9.6**, same database, no backup.

- **Food and water**, off by default (`FOOD_WATER_ENABLED 0`). Turn it on in
  F8 → SETUP → SURVIVAL CONFIG.
- **Food pallets and water barrels in towns.**
- **Town vehicles and spawn loadouts are per map now**, in `configs/map/<Map>/`.
- **First owner by `/claim`** — a new server shows a one-time code in its log; type it
  in chat to become owner.

---

## 2026-10-20 — Mod 1.0.20

**What you do: nothing.** The Workshop updates the mod. Gateway stays on **0.9.6**,
same database, no backup.

New, and all optional:

- **`STORAGE_MODE LOCAL`** — save players to files on the server instead of the
  gateway and MySQL. Every existing server stays on `STORAGE_MODE GATEWAY`. Switching
  modes starts every player fresh; there is no import between the two.
- **Creature AI mods** such as Project Outbreak work in HF events and missions. HF does
  not include or require them.
- **Selling at the stores** — quick-sell buttons, crates and vehicles. Two new settings,
  `SUPPLY_SELL_RATE` and `SELL_STARTING_GEAR`, are added to your config on their own.
- **F8 SERVER tab** with DATABASE, FILES/LOGS and SERVER HEALTH.

---

## 2026-09-20 — Mod 1.0.19

**What you do: nothing.** The Workshop updates the mod. Gateway stays on **0.9.6**,
the database is untouched, no backup needed.

### Normal players could not build

1.0.18 shipped with base building working for **admins only**. A player who used an
entrenching tool got Arma's own refusal — *"you have no rights to open the
interface"* — and nothing happened.

**It was easy to miss, and that is the point worth reading.** Anyone with admin
rights could build normally, so the server looked fine from the only seat most
owners sit in. Nothing was lost or damaged; players simply could not build, and
nothing in the server log said so.

If you are on 1.0.18 right now, **your players cannot build.** Restart the server
and the Workshop gives you 1.0.19.

### What changed

- **All players can build again**, whenever base building is switched on.
- **A refusal now says so.** If a player cannot build, they get a message on screen
  explaining why, instead of a tool that silently does nothing. It is also written
  to the server log, so you can see it without a debug build.
- **Turning base building off now closes the build menu**, rather than letting a
  player in and refusing the placement at the last moment. It takes effect
  immediately — no restart.
- **Game Master, Arma Vision, photo mode and Bohemia's server-admin tools stay
  staff-only.** Base building runs on Arma's editor, and 1.0.18 had shut the whole
  editor to keep players out of Game Master. 1.0.19 separates the two: players get
  the build menu and nothing else.

---

## How to upgrade the gateway

The steps are in one place: the setup site's **Upgrade the Mod + Gateway** tab,
**[Upgrade the gateway, step by step](https://motavar.github.io/HF_WastelandZ_SETUP/#upgrade-steps)**. Pick Windows
or Linux there and do the steps in order.

What stays true for every gateway release:

- Copy the whole gateway folder, not just `gateway.py`. Any file in the kit can
  change.
- There is no `config.py` in the kit, so nothing can overwrite yours.
- Back up the database before the first start of a new gateway.
- When it worked, the gateway prints its version, a line that starts
  `[UPGRADE] READY`, and `/api/ping` answers with `"status":"ok"`.

---

## Older releases

Everything before mod 1.0.18 — the release history, the old gateway and the guide
that went with it — is in [`archive/`](archive).
