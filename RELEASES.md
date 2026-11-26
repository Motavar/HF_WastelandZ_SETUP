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
| **Mod** | **1.0.18 or newer** | Workshop — automatic, nothing to do |
| **Gateway** | **0.9.6** | `gateway-0.9.6/` in this repo |
| **Game server** | **Arma Reforger 1.9.0.42** or newer | SteamCMD |

Check your gateway by looking at the first line it prints on start:

```
  WastelandZ Gateway v0.9.6
```

## Version history

Newest first. "Gateway" is the minimum that release needs.

| Date | Mod | Gateway | What it needed from you |
|---|---|---|---|
| 2026-11-05 | **1.0.21** | 0.9.6 | **Arma Reforger 1.9.** Update the mod. Same gateway, same database. See below. |
| 2026-10-20 | **1.0.20** | 0.9.6 | **Nothing — update the mod.** Same gateway, same database. Adds `STORAGE_MODE LOCAL` (run without the gateway, optional); see below. |
| 2026-09-20 | **1.0.19** | 0.9.6 | **Nothing — update the mod.** Same gateway, same database. Fixes base building for normal players; see below. |
| 2026-09-20 | **1.0.18** | **0.9.6** | **Database upgrade.** Back up first. The gateway migrates itself; you run no SQL. |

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

One procedure, every release, whether it changed one file or twenty. It is on the
setup site under **Update Gateway**, and it is the same five steps every time:

**1. Stop the gateway and back up the whole folder**

The whole folder, not just `gateway.py` — any file in the kit can change. Put the
extra `config.py` copy **outside** the folder you are about to overwrite.

**2. Update the reference kit**

`git pull` in your clone, or download the ZIP and unpack it over the same folder.

**3. Copy the gateway files across**

`sudo cp -r /opt/wastelandz_setup/gateway-0.9.6/. /opt/wastelandz-gateway/` on Linux,
`xcopy /E /Y C:\wastelandz_setup\gateway-0.9.6 C:\wastelandz-gateway\` on Windows.

There is no `config.py` in the repo, so nothing can overwrite yours.

**4. Install requirements**

`pip install -r requirements.txt`. Every time, no exceptions — it does nothing when
nothing is new, and skipping it is how an upgrade half-lands.

**5. Restart and check**

You want `status: ok` from `/api/ping` and the version banner naming the version you
just installed.

---

## Older releases

Everything before mod 1.0.18 — the release history, the old gateway and the guide
that went with it — is in [`archive/`](archive).
