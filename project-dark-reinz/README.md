# Project Dark Reinz: creature missions for Wasteland-Z

An optional pack for servers that run the **New York New York** map with the
**Project Outbreak** creature mods. It is a set of files for your server profile:
Wasteland-Z missions, town defence and settings in which zombies, beasts and bosses
take the place of soldiers.

- It is **not part of the Wasteland-Z mod** and does not change it.
- It only takes effect while the New York New York map runs.
- It needs **Wasteland-Z 1.0.23 or newer**.
- It has been played in short tests only, not yet on a dedicated server.
- The map and the creature mods are other authors' work. They are not in this pack;
  your server downloads them from the Workshop. The pack's install text lists them.

**Download:** [`PO_DarkReinz_pack_2026-12-26.zip`](PO_DarkReinz_pack_2026-12-26.zip)

The zip holds `INSTALL.txt` (the steps), `SETTINGS.txt` (a few server settings the map
was played with), an installer script and an `hf_wastelandz` folder to copy over your
server profile's own. Back up your profile folder first.

## INSTALL.txt, as shipped in the zip

```
PROJECT DARK REINZ - creature missions for Wasteland-Z on the New York New York map
Pack built 2026-12-26. Played for short tests only, not yet on a dedicated server.
Needs Wasteland-Z 1.0.23 or newer.

WHAT THIS IS
Wasteland-Z missions, town defence and settings for the New York New York map with
creature mods: zombies, beasts and bosses instead of soldiers. It is a set of files
for your server profile. It is not a mod and does not change the Wasteland-Z mod.
It only takes effect while the New York New York map runs; other maps play as before.

WHAT IS IN IT
  hf_wastelandz/missions/events/      72 creature events (WZ_PO_EV_...) and the event list
  hf_wastelandz/missions/templates/   92 creature missions (WZ_PO_MIS_...) and the mission list
  hf_wastelandz/missions/structuretest33/  the map's mission pool, Director list and mission spots
  hf_wastelandz/configs/map/structuretest33/  the map's towns, town tiers, stores, loot,
                                      search groups, team bases, and time and weather
The two list files (_index.json and _v2_index.json) list every creature mission AND
every mission the Wasteland-Z mod installs. Missions you made yourself are not on
them: see step 4.

1. ADD THE MODS TO YOUR SERVER
Add these to the "mods" list of your dedicated server's config, beside Wasteland-Z.
Players download them when they join.

  Wasteland-Z                      68A616565DECAB19
  New York New York (the map)      6AB943CE509124A6
  NY_Props                         2509E003925004A8
  NYC_EmpireState                  B10F5DD4F45982F0
  NYC_375Park                      C9CD5CF8DCBD76CF
  LA style building                667AF978ED10E460
  ERP CityProps                    6950A5E5446B3BD6
  Downtown buildings set           667B07B8F39CFEF7
  Residential Building             667AC4F9CC8BF97B
  Booses_Scaffolding_Assets_GM     65CB392F66E40C3B
  High-Rise Building 1             661717ECF8E65641
  Creature Melee AI                4FD4A1BD550793F4
  Project Outbreak Zombies         F1D4B9B5245B36ED
  Project Outbreak Infection       7B763100BAFA1F9A
  Project Outbreak Variety         384E32C2A832444E
  Project Outbreak Breach          6209E38AB237098E
  Project Outbreak Gadgets         6B9BD0DA529C0D1E
  Insectoids                       5779A4D9C36DFEC8
  Kurolisk                         6A48BCC038054A95
  Grimdark Horde                   A1C2ED1F87D04FF8
  Warbeasts                        9C6F9425B58142E7
  Maulkin                          135E4CF7BBB94766

Set the server's scenario to the map's Game Master scenario:
  {C0118362C0305E40}Missions/structuretest33.conf

2. STOP THE SERVER

3. BACK UP
Copy your server profile's hf_wastelandz/missions folder and its
hf_wastelandz/configs/map/structuretest33 folder (if you have one) somewhere safe.
That backup is how you go back.

4. COPY THE FILES
Copy the hf_wastelandz folder from this zip onto the hf_wastelandz folder in your
server profile. Replace every file when asked.
If you made missions or events of your own: the two list files from the pack do
not list them, so add their file names back into
  hf_wastelandz/missions/events/_index.json
  hf_wastelandz/missions/templates/_v2_index.json
from your backup. (The install tool below does this for you.)
If you already ran this map and changed its gear share group or hive settings:
copy those lines from your backup of
  configs/map/structuretest33/HFWastelandZ_server_structuretest33.conf
back into the new one. The game adds every missing setting at the next start with
its default.

5. SETTINGS (optional)
SETTINGS.txt lists a few settings that every map of the server shares, with the values
this map was played with. The pack does not change them.

6. START THE SERVER

GOING BACK
Stop the server, put the two backed-up folders back, start it.
To keep the pack but play another map, just run the other map.

INSTALL TOOL (optional, needs Python 3)
  python install_dark_reinz.py --profile <your server profile folder> --dry-run
  python install_dark_reinz.py --profile <your server profile folder>
It copies the pack, adds the pack's names to your two list files without removing
any, sets the map's time and weather lines without touching its other settings,
and saves every file it replaces in hf_wastelandz/_dark_reinz_backup_<date>/.
```

## Linux dedicated server: the commands

These commands installed the pack on an Ubuntu dedicated server on 2026-12-26. Replace
`<your service>` with the name of your server's service.

**1. Stop the server**

```bash
sudo systemctl stop <your service>
```

**2. Download the pack into its own folder**

```bash
mkdir -p ~/po_pack && cd ~/po_pack
wget https://github.com/Motavar/HF_WastelandZ_SETUP/raw/main/project-dark-reinz/PO_DarkReinz_pack_2026-12-26.zip
```

**3. Unzip it.** A fresh Ubuntu server has no `unzip`, so install it first.

```bash
sudo apt install unzip
unzip PO_DarkReinz_pack_2026-12-26.zip
```

**4. Find your profile folder and your server config**

```bash
systemctl cat <your service> | grep -i -E "profile|ExecStart|config"
find / -type d -name hf_wastelandz 2>/dev/null
```

The first shows the `-config` file and the `-profile` folder the server starts with. The
second shows where the Wasteland-Z folder really is; it can be one level deeper than the
`-profile` folder (for example `<-profile folder>/profile/hf_wastelandz`). The folder the
install tool needs is the one that **contains** `hf_wastelandz`. Ignore the result inside
`~/po_pack`; that is the pack itself.

**5. Try the install without changing anything**

```bash
python3 install_dark_reinz.py --profile <folder that contains hf_wastelandz> --dry-run
```

It lists every file as `new`, `replaced` or `merged`. On a server that never ran this map
the last line reads `207 new, 0 replaced, 2 merged`.

**6. Install**

```bash
python3 install_dark_reinz.py --profile <folder that contains hf_wastelandz>
```

Put `sudo` in front if it says permission denied.

**7. If you used `sudo`, give the new files back to the server's user.** Otherwise they
belong to `root` and the server cannot write to them.

```bash
sudo chown -R --reference=<folder that contains hf_wastelandz> <folder that contains hf_wastelandz>/hf_wastelandz
```

**8. Add the mods and set the scenario** in your server config (keep a copy first):

```bash
cp <your server config>.json ~/server_config.before_dark_reinz.json
nano <your server config>.json
```

Add the mods from step 1 of `INSTALL.txt` to the `mods` list and set `scenarioId` to
`{C0118362C0305E40}Missions/structuretest33.conf`. Then check both:

```bash
grep -n "scenarioId" <your server config>.json
python3 -m json.tool <your server config>.json > /dev/null && echo "config OK"
```

The second command prints `config OK`, or the line of a typing mistake such as a missing comma.

**9. Start the server and watch it**

```bash
sudo systemctl start <your service>
sudo journalctl -u <your service> -f
```

The first start downloads the map and the other mods, so it takes longer than usual.
Ctrl+C stops the watching, not the server. A line that says
`dependency ... can't be added` names a mod that is missing from your `mods` list.

**Going back:** stop the server, copy the files in
`hf_wastelandz/_dark_reinz_backup_<date>/` back over their originals, put your saved
server config back, start the server.
