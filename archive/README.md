# Wasteland-Z — Archive

Older releases, kept for reference. **Nothing here is maintained.** The current
guide and kit are at the [top of this repo](..).

| What | Where |
|---|---|
| The guide as it was for mod 1.0.16 / gateway 0.7.1, plus the one-time database upgrade to gateway 0.9.6 | [archive.html](https://motavar.github.io/HF_WastelandZ_SETUP/archive.html) |
| Gateway 0.7.1 | [`gateway-1.0.16/`](gateway-1.0.16) |

## Release history before mod 1.0.18

| Date | Mod | Gateway | What it needed from you |
|---|---|---|---|
| 2026-08-26 | 1.0.16 | **0.7.1** | **Security update — re-download the gateway.** See below. |
| 2026-08-21 | **1.0.16** | 0.7.1 | Nothing. Towing keybinds returned (B sling, R heli start), loose props re-seat. |
| 2026-08-16 | 1.0.15 | 0.7.1 | **Arma Reforger 1.8.0.10.** The server does not start on older builds. |
| 2026-08-14 | 1.0.15 | 0.7.1 | Nothing. |
| 2026-08-09 | — | 0.7.1 | Nothing. Reward and vehicle-trunk loot pools became per-map. |
| 2026-07-16 | — | **0.7.1** | **Critical patch.** Replace `gateway.py`. Admin `/money` drops were not written to the database and vanished on restart. |
| 2026-07-16 | — | 0.7.0 | Nothing. Weight/speed dial, realtime stamina tuning. |
| 2026-07-04 | **1.0.0** | 0.7.0 | First public release. |
| 2026-06-30 | — | **0.7.0** | Hive-shared schema. |

---

## 2026-08-26 — Security update, gateway 0.7.1

**Re-download the gateway even though the version number has not changed.**

A server configured with an **empty** or **placeholder** `api_key` authenticated
every anonymous request. `check_auth` reads the `api_key` parameter with a default
of `""`, so a configured key of `""` matched a caller who sent no key at all — and
answered them. That reaches your economy database, and nothing in the log said so.

It was reachable from a `config.py` with no `SERVERS` list and no `API_KEY`.
Placeholder keys are now refused for the same reason: `CHANGE_ME_*` is published in
this kit's own `config.example.py`, so running on one is running on a key anybody
can read.

The gateway now refuses to start and names the offending servers, and refuses the
request as well, so neither path can be missed.

**The version stays 0.7.1 on purpose.** The mod checks it for exact equality;
calling this 0.7.2 would print `GATEWAY VERSION MISMATCH` on your console every 60
seconds and warn your admins in game, for a gateway that is correct.

**What to do:** follow the five-step update on the setup site's **Update Gateway**
tab. Your `config.py` is untouched. If your gateway refuses to start afterwards
and names a server, that server's key was one of the bad ones — generate a real
one:

```
python -c "import secrets; print(secrets.token_hex(32))"
```

Put it in `config.py` under `SERVERS`, and the **same** value in that server's
`HFWastelandZ_secrets.conf` (`API_KEY` line).

---

## 2026-08-21 — Mod 1.0.16

No gateway change, no database change, no config change.

Towing and slinging keybinds ship and are rebindable in **Options → Controls** — `B`
for the sling from the pilot seat, `R` for the instant helicopter start. Locked
mission rewards refuse tow and sling. The heli tow menu is engine-off only. Loose
props re-seat server-side instead of falling through the world.

---

## 2026-08-16 — Arma Reforger 1.8.0.10 required

**The server does not start on an older game build**, and there is no
older-compatible build of the mod to fall back to.

1.8.0.10 removed 137 script API members with **no deprecation cycle** — the
published deprecation list was byte-identical to the previous version's, so nothing
warned in advance. Three of those removals sat in mod code paths.

Update the game server with SteamCMD and restart. See the **Upgrade** tab.

---

## 2026-07-16 — Critical patch, gateway 0.7.1

Admin `/money` drops were not written to the database and vanished on the next
restart. Everything else kept working, which is why it was easy to miss.

Replace `gateway.py` and restart. No schema change.

---

## 2026-06-30 — Gateway 0.7.0, hive-shared schema

Money, bank and gear became shared across every server pointing at the same
database with the same `HIVE_ID`.

On this schema a hive shares **all three** — there is no setting that shares money
but keeps gear separate. So every server in a hive should run the **same mod set**:
gear is stored as item references, and an item whose mod is missing on the
destination cannot be restored there.

Splitting gear into groups while keeping one bank is what the next release adds.

---

---

## Backing up before the database upgrade

**Moving up from 1.0.16 changes the database.** Back up before you start the new
gateway for the first time — once the database is upgraded, an older gateway
refuses to start against it, so the dump is the only way back:

**On Linux**, `sudo` gets mysqldump in through the local socket, so MySQL never
asks for its own password:

```
sudo mysqldump wastelandz > ~/wz-backup-before-0.9.6.sql
chmod 600 ~/wz-backup-before-0.9.6.sql
```

**On Windows** there is no socket equivalent, so this one asks for the
`wastelandz` password from `config.py`. Use `--result-file`, not `>` — a
Command Prompt redirect can translate line endings inside the dump and
produce a file that will not restore:

```
mkdir D:\wz-backups
cd /d D:\wz-backups
mysqldump -u wastelandz -p --result-file=wz-backup-before-0.9.6.sql wastelandz
```

**Then look at it**, because a backup you did not check is not a backup:

```
ls -lh ~/wz-backup-before-0.9.6.sql        # Linux - expect megabytes
tail -1 ~/wz-backup-before-0.9.6.sql       # must say "Dump completed"
```

```
dir D:\wz-backups\wz-backup-before-0.9.6.sql
findstr /c:"Dump completed" D:\wz-backups\wz-backup-before-0.9.6.sql
```

The gateway applies its own migrations on start. **You never run SQL by hand.**

See [`RELEASES.md`](RELEASES.md) for the version history, and the
**Upgrade 1.0.16 to 1.0.18+** tab of the archived guide for the step-by-step.
