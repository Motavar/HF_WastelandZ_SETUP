# Wasteland-Z — Server Setup

> ## 🟧 CURRENT RELEASE · 2026-11-28
> # Wasteland-Z 1.0.22
> **Hold what's yours.**
>
> - **Bases:** carry a base console, set it down and deploy it.
> - **Bases on wheels:** deploy a construction truck as a base, pack it up and drive on.
> - **Base storage:** your own storage at any base you can use, plus a shared one per base.
> - **Garages:** store any vehicle at a vehicle store with everything in it.
> - **Airdrops:** a sealed container drops under red smoke. Break the lock, or tow it away.
> - **Town capture:** hold a town and its store opens for your side.
> - **House search:** search furniture in houses for loot.
> - **Missions:** missions can change weather and time of day.
> - **New HUD:** minimap, compass, load meter and alert themes.
> - **Spawning:** spawn in a town where your squad is. A warning when a stranger enters your town.
> - **Stats:** kills, deaths, money and missions counted, with Top 10 leaderboards.
> - **Server owners:** a new in-game menu, custom gun stores, item tiers and a mission editor.
>
> **[Get it on the Workshop](https://reforger.armaplatform.com/workshop/68A616565DECAB19-Wasteland-Z)** · **[Join our Discord](https://discord.gg/QKV8hEGBfc)**
>
> **Before you update:** database servers need gateway 1.0.0. Back up the database first, then follow
> **[the upgrade steps](https://motavar.github.io/HF_WastelandZ_SETUP/#upgrade-steps)**. Servers on local files only need a restart.

> ### 📖 [Read the setup guide](https://motavar.github.io/HF_WastelandZ_SETUP/)
> The full step-by-step as a web page — pick Windows or
> Linux, and follow the numbered steps.
>
> ### ⬇ [Download the kit (ZIP)](https://github.com/Motavar/HF_WastelandZ_SETUP/archive/refs/heads/main.zip)
> Everything in this repo in one file. No git or GitHub account needed.

**(EXPERIMENTAL DOCUMENTATION - UNTESTED)** — written with AI assistance; the
information may not be correct. As a server admin you use this kit at your own
risk. The full disclaimer is shown when you open the guide.

## Which gateway do I need?

**The mod updates itself** from the Reforger Workshop every time your server
starts. **The gateway is the part you host**, and it has to match the mod.

| Your mod | Needs gateway | Folder in this repo | |
|---|---|---|---|
| **1.0.22 and newer** | **1.0.0** | [`gateway-1.0.0/`](gateway-1.0.0) | **Current** |
| 1.0.18 to 1.0.21 | 0.9.6 | [`gateway-0.9.6/`](gateway-0.9.6) | Previous |

**Mod 1.0.22 and newer needs gateway 1.0.0.**

Not sure which you have? Your server console prints it on start as
`[HF] WastelandZ <version>`.

> ⚠ **BACK UP YOUR DATABASE FIRST.** Gateway 1.0.0 upgrades the database on its
> first start. After that, gateway 0.9.6 cannot use the database unless a backup
> from before the upgrade is restored.
>
> ### ⬆ [Upgrade the gateway to 1.0.0, step by step](https://motavar.github.io/HF_WastelandZ_SETUP/#upgrade-steps)
> The steps are in one place: the guide's **Upgrade the Mod + Gateway** tab. They
> start with the backup and include the download link for the gateway 1.0.0 kit.
> What changed in each release: [`RELEASES.md`](RELEASES.md).

> ⚠ **The two halves are not interchangeable.** On a server that uses the
> gateway, the new mod saves nothing and loads nothing while the gateway is older
> than 1.0.0. The server keeps running, and players and admins see a message that
> the gateway must be upgraded. Servers on `STORAGE_MODE LOCAL` (local files, no
> gateway) are not affected.

See [`RELEASES.md`](RELEASES.md) for the version history.

## What is this?

**[Arma Reforger](https://reforger.armaplatform.com/)** is Bohemia
Interactive's military simulation game (PC and Xbox), built on the Enfusion
engine — the platform that succeeds Arma 3. Anyone can host a dedicated
server, and mods install themselves: when a player joins a modded server, the
game downloads its mods automatically from the built-in Workshop.

**[Wasteland-Z](https://wasteland-z.com/)** is a hardcore PVP open-world mod
for Arma Reforger, by **Heavy Forge, Inc.** The world after the Z — the
outbreak ended, the cities emptied, and what survived now scavenges, fights,
and trades for what's left. Town-based scarcity loot, missions, gun / general
/ vehicle stores, a server-authoritative money economy with ATM banking,
three-faction PVP, and a cross-server hive: the same money, bank and gear on
every server in a cluster. It runs on top of any Game Master scenario, on any
map. The gameplay concept honors the A3 Wasteland lineage, rebuilt ground-up
for Reforger. It's published on the
**[Reforger Workshop](https://reforger.armaplatform.com/workshop/68A616565DECAB19)**
(mod ID `68A616565DECAB19`) — this kit already pre-lists it in every server
config, so it downloads and loads automatically.

**This repo is the server side.** It exists for admins who want to **host** a
Wasteland-Z server: the step-by-step setup guide, the gateway program (the
bridge between game servers and the MySQL database holding player money and
gear), the database schema, example configs, and start/stop scripts for
Windows and Linux.

**Just want to play?** You need nothing from here — find a Wasteland-Z server
in the Reforger server browser and join. The mod installs itself.

## ⚠ One setting you must not skip

Your `server1.json` needs this block inside `"game"`, and the example configs
in this kit already ship it:

```json
"missionHeader": {
  "m_sName": "WASTELAND Z",
  "m_eSaveTypes": 0,
  "m_bIsSavingEnabled": false
}
```

With the game's own saving **on**, the engine restores a saved copy of the
world on start and Wasteland-Z then builds the world again on top of it — so
you get **two of everything**. The symptom admins report first is **every town
listed twice**; stores, markers and map circles double the same way.

Nothing is lost by turning it off. Money, bank, gear, position and vehicles all
live in your MySQL database through the gateway.

## What the guide covers

# 🟢 [Open the guide → ( START HERE )](https://motavar.github.io/HF_WastelandZ_SETUP/)

(Linux users: the guide's Step 1 clones this repo straight onto the server —
no ZIP needed.)

- **New — Server Setup:** SteamCMD, the Reforger dedicated server, MySQL,
  Python, the gateway, and the ready-made `server1.json`.
- **[Upgrade the Mod + Gateway](https://motavar.github.io/HF_WastelandZ_SETUP/#upgrade-steps):** the gateway upgrade, one
  step at a time: the backup, the download, the version check, the copy, and
  what you should see after each step.
- **Upgrade the Game (Steam):** updating Arma Reforger itself.
- **Server Administration, Hives & Gear, Mission Setup, Troubleshooting.**

## What's in this repo

| Folder / file | What it is |
|---|---|
| `index.html` | The step-by-step setup guide (open it in a browser). |
| `gateway-1.0.0/` | Gateway **1.0.0**, the current one. Includes `migrate.py` and the upgrade steps in `migrations/`. |
| `gateway-0.9.6/` | Gateway **0.9.6**, the previous one, for mod 1.0.18 to 1.0.21. |
| `archive/` | Older releases: the earlier gateway, its guide and the release history before mod 1.0.18. Not maintained. |
| `RELEASES.md` | Version history and which gateway each mod needs. |
| `gateway-1.0.0/setup_database.sql` | Every database table, defined in one file. **The gateway applies it on every start**, so you never run SQL by hand. Do not load it yourself. It only ever adds — running it again changes nothing. |
| `gateway-1.0.0/migrate.py` | Applies the schema on start, then the numbered steps in `migrations/` the database has not had. Records what it applied so nothing runs twice. The step that removes data runs last, and only after its checks pass. It prints `READY` or `NOT READY`. |
| `*/config.example.py` | Settings template — copy to `config.py` and fill in. Your `config.py` is never in this repo, so an update cannot overwrite it. |
| `*/start_gateway.bat` | Windows one-click start. |
| `configs/` | Example server settings (loot, vehicles, towns, admins, loadouts…). [`configs/README.md`](configs/README.md) lists each file; every setting is documented inside its file. |
| `missions/` | Reward templates for the mission system + a guide to authoring missions in-game. |
| `server/` | Game-server kit: SteamCMD install script, example `server1.json`, start/stop batch files with auto-restart loop. |

## Requirements

- A Windows or Linux machine that stays on. The guide installs everything
  else: the Reforger dedicated server downloads via SteamCMD (no Steam
  account needed), the **Wasteland-Z** mod auto-downloads from the Reforger
  Workshop on first server start, and it walks through **Python 3.12+**
  and **MySQL 8**.

## The guide as a web page

The guide is published with GitHub Pages at
**<https://motavar.github.io/HF_WastelandZ_SETUP/>**. Running a fork? Enable it
on yours: **Settings → Pages → Deploy from a branch → `main` / `/ (root)`** —
live at `https://<your-username>.github.io/HF_WastelandZ_SETUP/` after a
minute.

---

By **Motavar** · [Wasteland-Z.com](https://wasteland-z.com) · [HeavyForge.com](https://heavyforge.com) · [Motavar@Judgement.net](mailto:Motavar@Judgement.net)
