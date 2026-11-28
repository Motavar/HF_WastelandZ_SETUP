"""
WastelandZ Gateway - database upgrade

Called once by gateway.py at start, before the gateway listens.

What it does, in order:
  1. Looks at the database and decides which of four cases it is:
       new       no tables yet
       current   every numbered step in migrations/ is recorded
       upgrade   one or more numbered steps are not recorded yet
       too old   last used with a gateway older than 0.9.6
  2. new:      creates the tables from setup_database.sql and records every
               numbered step as done.
     current:  applies setup_database.sql (it changes nothing when the tables
               exist) and checks the text setting of every table.
     too old:  changes nothing and says which gateway to install first.
     upgrade:  saves its own copy of the database when the drive has room
               for it, applies setup_database.sql, gives every table the one
               text setting, runs the missing steps in number order, checks
               the result, and only then runs the steps that remove data.
  3. Prints READY or NOT READY. On NOT READY the gateway does not listen.

Files it reads:   setup_database.sql, migrations/NNNN_name.sql
Files it writes:  backups/<database>_before_upgrade_<time>.sql and a
                  .RESTORE.txt beside it, before an upgrade, when the drive
                  has room.
It runs no other program and contacts nothing except the database.
"""

import os
import re
import shutil
import time
from datetime import datetime

import mysql.connector
from mysql.connector.conversion import MySQLConverter

MIGRATIONS_DIRNAME = "migrations"
SCHEMA_FILENAME = "setup_database.sql"
BACKUPS_DIRNAME = "backups"

# The text setting every table must have.
TEXT_SETTING = "utf8mb4_unicode_ci"

# The last numbered step of gateway 0.9.6. A database that has tables but
# has not had this step was last used with an older gateway.
LAST_STEP_OF_0_9_6 = 93

# Tables of gateway 0.9.6 that setup_database.sql does not define. They
# count as the gateway's own tables until a step removes them.
TABLES_OF_OLDER_GATEWAYS = ("player_stats_daily", "hf_bases", "hf_base_access")

# Where an admin finds the upgrade instructions.
INSTRUCTIONS = "wasteland-z.com, ADMIN SETUP"

# The gateway saves its own copy before an upgrade when the drive has this
# many times the database's size free, and this many bytes more.
COPY_SPACE_FACTOR = 3
COPY_SPACE_LEFT_BYTES = 1024 * 1024 * 1024

# The first line of every file write_backup makes. restore_backup loads only
# files that start with it.
BACKUP_FIRST_LINE = "-- HF WastelandZ gateway: copy of the database before an upgrade."

# The last line of every file write_backup makes. A file without it was cut
# short and is not loaded.
BACKUP_LAST_LINE = "-- HF WastelandZ gateway: end of the copy."

# The highest numbered step this gateway ships. The gateway does not serve
# when that file is missing from migrations/.
LAST_STEP_OF_THIS_GATEWAY = 96

# write_backup starts a new INSERT statement once one holds this many bytes.
BACKUP_STATEMENT_BYTES = 1_000_000

# Tables that numbered steps add rows to. Every other table must have the
# same number of rows after the upgrade as before it.
TABLES_THAT_MAY_GROW = ("ranked_values", "ranked_last_batch", "player_data", "schema_migrations")

# A step whose SQL contains one of these words removes data.
_REMOVES_DATA = re.compile(r"\b(DROP|TRUNCATE|DELETE|REPLACE\s+INTO)\b", re.IGNORECASE)

_STEP_FILENAME = re.compile(r"^(\d{4})_(.+)\.sql$", re.IGNORECASE)
_TABLE_NAME = re.compile(r"^[A-Za-z0-9_]+$")

_CONVERTER = MySQLConverter("utf8mb4")


def _say(text=""):
    """Print one line of the upgrade report."""
    print(f"[UPGRADE] {text}" if text else "[UPGRADE]")


# ------------------------------------------------------------------
# Reading SQL files
# ------------------------------------------------------------------

def _strip_sql_comments(sql):
    """Return the SQL without -- comments and /* */ comments. Used only to
    look for the words that mark a removing step; the SQL that runs is the
    file's own text."""
    sql = re.sub(r"/\*.*?\*/", " ", sql, flags=re.DOTALL)
    sql = re.sub(r"--[^\n]*", " ", sql)
    return sql


def _split_statements(sql):
    """Split the text of a SQL file into single statements at each ';' that
    is not inside quotes or a comment."""
    out, buf = [], []
    i, n = 0, len(sql)
    in_single = in_double = in_line = in_block = False

    while i < n:
        ch = sql[i]
        nxt = sql[i + 1] if i + 1 < n else ""

        if in_line:
            if ch == "\n":
                in_line = False
            buf.append(ch)
            i += 1
        elif in_block:
            buf.append(ch)
            i += 1
            if ch == "*" and nxt == "/":
                buf.append(nxt)
                i += 1
                in_block = False
        elif in_single:
            buf.append(ch)
            i += 1
            if ch == "'" and nxt == "'":
                buf.append(nxt)
                i += 1
            elif ch == "'":
                in_single = False
        elif in_double:
            buf.append(ch)
            i += 1
            if ch == '"':
                in_double = False
        elif ch == "-" and nxt == "-":
            in_line = True
            buf.append(ch)
            i += 1
        elif ch == "/" and nxt == "*":
            in_block = True
            buf.append(ch)
            buf.append(nxt)
            i += 2
        elif ch == ";":
            out.append("".join(buf).strip())
            buf = []
            i += 1
        else:
            if ch == "'":
                in_single = True
            elif ch == '"':
                in_double = True
            buf.append(ch)
            i += 1

    out.append("".join(buf).strip())
    return [s for s in out if _strip_sql_comments(s).strip()]


def _run_sql(conn, sql):
    """Run every statement of one SQL file, in order, and commit. An error
    names the statement that failed."""
    cur = conn.cursor()
    try:
        for number, statement in enumerate(_split_statements(sql), start=1):
            try:
                cur.execute(statement)
                if cur.with_rows:
                    cur.fetchall()
            except mysql.connector.Error as err:
                head = " ".join(statement.split())[:120]
                raise mysql.connector.Error(
                    msg=f"statement {number} failed [{head}...]: {err}") from err
        conn.commit()
    finally:
        cur.close()


def _read_file(path):
    """Return the text of one file."""
    with open(path, "r", encoding="utf-8") as fh:
        return fh.read()


def _discover_steps(migrations_dir):
    """Return [(number, name, path)] for every migrations/NNNN_name.sql, in
    number order. Subfolders are not read."""
    found = []
    if not os.path.isdir(migrations_dir):
        return found
    for entry in os.listdir(migrations_dir):
        match = _STEP_FILENAME.match(entry)
        if match:
            found.append((int(match.group(1)), match.group(2),
                          os.path.join(migrations_dir, entry)))
    found.sort(key=lambda step: step[0])
    return found


# ------------------------------------------------------------------
# Reading the database's own catalogue
# ------------------------------------------------------------------

def _query(conn, sql, params=()):
    """Run one read and return all rows."""
    cur = conn.cursor()
    try:
        cur.execute(sql, params)
        return cur.fetchall()
    finally:
        cur.close()


def _table_names(conn):
    """Every table of the connected database, by name."""
    rows = _query(conn,
        "SELECT TABLE_NAME FROM information_schema.TABLES "
        "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE' "
        "ORDER BY TABLE_NAME")
    names = [str(row[0]) for row in rows]
    for name in names:
        if not _TABLE_NAME.match(name):
            raise ValueError(f"table name not supported: {name!r}")
    return names


def _column_exists(conn, table, column):
    """True when the table has a column of that name."""
    rows = _query(conn,
        "SELECT COUNT(*) FROM information_schema.COLUMNS "
        "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = %s AND COLUMN_NAME = %s",
        (table, column))
    return int(rows[0][0]) > 0


def _row_counts(conn):
    """{table: number of rows} for every table."""
    counts = {}
    for table in _table_names(conn):
        counts[table] = int(_query(conn, f"SELECT COUNT(*) FROM `{table}`")[0][0])
    return counts


def _recorded_steps(conn):
    """The step numbers recorded in schema_migrations, or an empty set when
    that table does not exist."""
    if "schema_migrations" not in _table_names(conn):
        return set()
    return {int(row[0]) for row in _query(conn, "SELECT version FROM schema_migrations")}


def _record_step(conn, number, name, gateway_version):
    """Write one row to schema_migrations."""
    cur = conn.cursor()
    cur.execute(
        "INSERT INTO schema_migrations (version, name, gateway_version) "
        "VALUES (%s, %s, %s) ON DUPLICATE KEY UPDATE applied_at = applied_at",
        (number, name[:128], (gateway_version or "")[:16]))
    conn.commit()
    cur.close()


def current_schema_version(conn):
    """The highest step number recorded, or 0. Shown by /api/ping."""
    try:
        recorded = _recorded_steps(conn)
    except mysql.connector.Error:
        return 0
    return max(recorded) if recorded else 0


def _gateway_tables(base_dir):
    """The names of the gateway's own tables: every table that
    setup_database.sql creates, plus the tables of older gateways."""
    sql = _read_file(os.path.join(base_dir, SCHEMA_FILENAME))
    names = re.findall(r"^CREATE TABLE IF NOT EXISTS (\w+)", sql, flags=re.MULTILINE)
    return set(names) | set(TABLES_OF_OLDER_GATEWAYS)


def _tables_with_wrong_text_setting(conn, base_dir):
    """[(table, setting)] for each of the gateway's own tables whose text
    setting is not TEXT_SETTING. Other tables in the database are left alone."""
    own = _gateway_tables(base_dir)
    rows = _query(conn,
        "SELECT TABLE_NAME, TABLE_COLLATION FROM information_schema.TABLES "
        "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE' "
        "AND TABLE_COLLATION <> %s ORDER BY TABLE_NAME", (TEXT_SETTING,))
    return [(str(row[0]), str(row[1])) for row in rows if str(row[0]) in own]


# ------------------------------------------------------------------
# The gateway's own copy of the database (written before an upgrade, when there is room)
# ------------------------------------------------------------------

def _database_bytes(conn):
    """Size of the data in the connected database, as the database reports it."""
    rows = _query(conn,
        "SELECT COALESCE(SUM(DATA_LENGTH), 0) FROM information_schema.TABLES "
        "WHERE TABLE_SCHEMA = DATABASE()")
    return int(rows[0][0])


def _megabytes(byte_count):
    """A number of bytes as text in megabytes."""
    return f"{byte_count / (1024 * 1024):,.1f} MB"


def _sql_value(value):
    """One column value written as SQL text, as bytes."""
    return bytes(_CONVERTER.quote(_CONVERTER.escape(_CONVERTER.to_mysql(value))))


def write_backup(conn, db_config, out_dir, reason):
    """Save every table of the database to one .sql file in out_dir, through
    the database connection. Returns the file's path, or None when it could
    not be written. Each statement in the file is one line."""
    os.makedirs(out_dir, exist_ok=True)
    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    path = os.path.join(out_dir, f"{db_config['database']}_before_upgrade_{stamp}.sql")
    saved = {}
    cur = conn.cursor()
    try:
        cur.execute("START TRANSACTION WITH CONSISTENT SNAPSHOT")
        tables = _table_names(conn)
        with open(path, "wb") as fh:
            fh.write(BACKUP_FIRST_LINE.encode("utf-8") + b"\n")
            fh.write(b"-- Restore it with:  python gateway.py --restore-backup <this file>\n")
            fh.write(b"SET NAMES utf8mb4;\n")
            fh.write(b"SET FOREIGN_KEY_CHECKS = 0;\n")
            fh.write(b"SET sql_mode = 'NO_AUTO_VALUE_ON_ZERO';\n")
            for table in tables:
                cur.execute(f"SHOW CREATE TABLE `{table}`")
                create = str(cur.fetchone()[1]).replace("\r", " ").replace("\n", " ")
                fh.write(f"DROP TABLE IF EXISTS `{table}`;\n".encode("utf-8"))
                fh.write(create.encode("utf-8") + b";\n")
                cur.execute(f"SELECT * FROM `{table}`")
                columns = ", ".join(f"`{name}`" for name in cur.column_names)
                head = f"INSERT INTO `{table}` ({columns}) VALUES ".encode("utf-8")
                saved[table] = 0
                batch, batch_bytes = [], 0
                while True:
                    row = cur.fetchone()
                    if row is not None:
                        text = b"(" + b",".join(_sql_value(v) for v in row) + b")"
                        batch.append(text)
                        batch_bytes += len(text)
                        saved[table] += 1
                    if batch and (row is None or batch_bytes >= BACKUP_STATEMENT_BYTES):
                        fh.write(head + b",".join(batch) + b";\n")
                        batch, batch_bytes = [], 0
                    if row is None:
                        break
            fh.write(BACKUP_LAST_LINE.encode("utf-8") + b"\n")
        conn.commit()
    except (mysql.connector.Error, OSError, TypeError, ValueError) as err:
        _say(f"The gateway's copy could not be written: {err}")
        _remove_file(path)
        return None
    finally:
        try:
            cur.close()
        except mysql.connector.Error:
            pass

    _write_restore_note(path, db_config, saved, reason)
    _say(f"Gateway copy written: {os.path.abspath(path)}")
    _say(f"  {os.path.getsize(path):,} bytes, {len(saved)} tables, "
         f"{sum(saved.values()):,} rows")
    return path


def _write_restore_note(path, db_config, saved, reason):
    """Write <backup>.RESTORE.txt: what the copy holds and how to put it back."""
    name = os.path.basename(path)
    lines = [
        "HF WastelandZ - database copy made by the gateway",
        "",
        f"Taken    : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}",
        f"Reason   : {reason}",
        f"Database : {db_config['database']} on {db_config['host']}:{db_config['port']}",
        f"File     : {name}  ({os.path.getsize(path):,} bytes)",
        "",
        "Rows saved per table:",
    ]
    lines += [f"  {table:<24} {rows:,}" for table, rows in sorted(saved.items())]
    lines += [
        "",
        "To put it back:",
        "  1. Stop the game server and the gateway.",
        "  2. From the gateway folder run:",
        f"       python gateway.py --restore-backup \"backups/{name}\"",
        "     It removes every table in the database and loads this file.",
        "     (The mysql program can load the file too:",
        f"       mysql -h {db_config['host']} -P {db_config['port']} -u {db_config['user']} -p "
        f"{db_config['database']} < \"{name}\" )",
        "  3. Put back the gateway files of the version that made this database.",
        "  4. Start the gateway.",
        "",
    ]
    try:
        with open(path + ".RESTORE.txt", "w", encoding="utf-8", newline="\n") as fh:
            fh.write("\n".join(lines))
    except OSError as err:
        _say(f"The restore note could not be written: {err}")


def _remove_file(path):
    """Delete one file if it exists."""
    try:
        if os.path.exists(path):
            os.remove(path)
    except OSError as err:
        _say(f"Could not delete {path}: {err}")


def _backup_file_problem(path):
    """Read a whole file and say why it is not a complete copy made by
    write_backup, or return '' when it is one. Nothing is changed."""
    if not os.path.isfile(path):
        return f"file not found: {path}"
    allowed = ("SET ", "DROP TABLE IF EXISTS `", "CREATE TABLE `", "INSERT INTO `")
    tables = 0
    last = ""
    try:
        with open(path, "r", encoding="utf-8", newline="\n") as fh:
            if fh.readline().rstrip("\n") != BACKUP_FIRST_LINE:
                return "this file was not made by the gateway (first line differs)"
            for number, line in enumerate(fh, start=2):
                statement = line.rstrip("\n")
                if statement:
                    last = statement
                if not statement or statement.startswith("--"):
                    continue
                if not statement.startswith(allowed) or not statement.endswith(";"):
                    return f"line {number} is not a complete statement; the file is damaged or cut short"
                if statement.startswith("CREATE TABLE `"):
                    tables += 1
    except (OSError, UnicodeDecodeError) as err:
        return f"the file could not be read: {err}"
    if last != BACKUP_LAST_LINE:
        return "the file is cut short (its last line is missing)"
    if tables == 0:
        return "the file holds no tables"
    return ""


def restore_backup(conn, path):
    """Load a file made by write_backup. The whole file is read and checked
    first; only then is every table in the database removed and the file
    loaded. Returns (ok, message)."""
    problem = _backup_file_problem(path)
    if problem:
        return False, f"{problem}. Nothing was changed."
    cur = conn.cursor()
    statements = 0
    try:
        cur.execute("SET FOREIGN_KEY_CHECKS = 0")
        for table in _table_names(conn):
            cur.execute(f"DROP TABLE `{table}`")
        with open(path, "r", encoding="utf-8", newline="\n") as fh:
            for line in fh:
                statement = line.rstrip("\n")
                if not statement or statement.startswith("--"):
                    continue
                cur.execute(statement[:-1])
                if cur.with_rows:
                    cur.fetchall()
                statements += 1
        conn.commit()
    except (mysql.connector.Error, OSError, UnicodeDecodeError) as err:
        return False, (f"restore stopped after {statements} statements: {err}. The database "
                       f"is incomplete. Fix the cause and run the restore again.")
    finally:
        try:
            cur.close()
        except mysql.connector.Error:
            pass
    return True, f"{statements} statements loaded from {os.path.basename(path)}"


# ------------------------------------------------------------------
# What the upgrade is about to do
# ------------------------------------------------------------------

def _announce_upgrade(pending, wrong_setting):
    """Print the steps and table changes the upgrade is about to make."""
    _say("=" * 62)
    _say("THIS DATABASE IS BEING UPGRADED BEFORE THE GATEWAY SERVES.")
    _say(f"Instructions: {INSTRUCTIONS}")
    _say()
    for number, name, path in pending:
        removes = bool(_REMOVES_DATA.search(_strip_sql_comments(_read_file(path))))
        _say(f"  step {number:04d}  {name}{'   (removes data)' if removes else ''}")
    for table, setting in wrong_setting:
        _say(f"  text setting of {table}: {setting} -> {TEXT_SETTING}")
    _say()
    _say("The steps that remove data run last, and only if every check passes.")
    _say("After the upgrade this database works with gateway 1.0.0 and newer.")
    _say("Going back to an older gateway needs a backup restored.")
    _say("=" * 62)


def _room_for_a_copy(conn, backup_dir):
    """Decide whether the gateway saves its own copy first. Returns (yes,
    free_bytes, needed_bytes): yes when the drive of backup_dir has at least
    COPY_SPACE_FACTOR times the database's size free and COPY_SPACE_LEFT_BYTES
    more than that."""
    needed = COPY_SPACE_FACTOR * _database_bytes(conn) + COPY_SPACE_LEFT_BYTES
    free = shutil.disk_usage(os.path.dirname(os.path.abspath(backup_dir))).free
    return free >= needed, free, needed


# ------------------------------------------------------------------
# Checks
# ------------------------------------------------------------------

def _check_text_setting(conn, base_dir):
    """Return a list of problems: one line per table with the wrong text
    setting."""
    return [f"table {table} has text setting {setting}, expected {TEXT_SETTING}"
            for table, setting in _tables_with_wrong_text_setting(conn, base_dir)]


def _check_row_counts(conn, before):
    """Return a list of problems: tables that are gone or whose row count
    changed since 'before'."""
    problems = []
    after = _row_counts(conn)
    for table, rows_before in sorted(before.items()):
        if table not in after:
            problems.append(f"table {table} is gone")
        elif table in TABLES_THAT_MAY_GROW:
            if after[table] < rows_before:
                problems.append(f"table {table} lost rows: {rows_before} -> {after[table]}")
        elif after[table] != rows_before:
            problems.append(f"table {table} row count changed: {rows_before} -> {after[table]}")
    return problems


def _check_gear_was_kept(conn):
    """Return a list of problems: players whose gear is in players.inventory
    and nowhere in player_data."""
    if not _column_exists(conn, "players", "inventory"):
        return []
    missing = int(_query(conn,
        "SELECT COUNT(*) FROM players p "
        "WHERE p.inventory IS NOT NULL AND p.inventory <> '' AND p.inventory <> '[]' "
        "AND JSON_VALID(p.inventory) "
        "AND NOT EXISTS (SELECT 1 FROM player_data pd WHERE pd.player_uid = p.player_uid "
        "AND pd.hive_id = p.hive_id AND pd.namespace = 'inventory')")[0][0])
    if missing:
        return [f"{missing} player(s) have gear in players.inventory and no gear record in player_data"]
    return []


# Old column in player_stats_daily -> name in ranked_values.
_CARRIED_STATS = (
    ("kills", "kills"), ("deaths", "deaths"), ("playtime_seconds", "playtime_s"),
    ("money_earned", "money_earned"), ("money_spent", "money_spent"),
    ("distance_traveled", "distance_m"), ("longest_life_sec", "longest_life_s"),
    ("hvt_kills", "hvt_kills"), ("missions_completed", "missions"),
)

# How step 0094 names the period of an old row, per kind of period, and the
# pattern its rows have in ranked_values.
_CARRIED_PERIODS = (
    ("all time", "'ALL'", "ALL"),
    ("years", "CONCAT('Y', DATE_FORMAT(d.stat_date, '%Y'))", "Y%"),
    ("months", "CONCAT('M', DATE_FORMAT(d.stat_date, '%Y%m'))", "M%"),
)


def _check_stats_were_carried(conn):
    """Return a list of problems: for each stat and each kind of period, the
    rows that step 0094 writes (worked out again from player_stats_daily,
    grouped the way the step groups it) against the rows in ranked_values."""
    if "player_stats_daily" not in _table_names(conn):
        return []
    problems = []
    for old_column, new_name in _CARRIED_STATS:
        total = "SUM"
        if old_column == "longest_life_sec":
            total = "MAX"
        for label, period_sql, period_like in _CARRIED_PERIODS:
            expected = _query(conn,
                "SELECT COALESCE(SUM(t.v), 0), COUNT(*) FROM ("
                f"SELECT ROUND({total}(d.`{old_column}`)) AS v FROM player_stats_daily d "
                "LEFT JOIN hive_servers hs ON hs.hive_id = d.hive_id AND hs.server_id = d.server_id "
                "GROUP BY d.hive_id, COALESCE(NULLIF(hs.gear_group, ''), 'ALPHA'), d.player_uid, "
                f"{period_sql} HAVING v > 0) t")[0]
            found = _query(conn,
                "SELECT COALESCE(SUM(value), 0), COUNT(*) FROM ranked_values "
                "WHERE namespace = 'stats' AND name = %s AND detail = '' AND period LIKE %s",
                (new_name, period_like))[0]
            if int(expected[0]) != int(found[0]) or int(expected[1]) != int(found[1]):
                problems.append(
                    f"stat {new_name}, {label}: expected {int(expected[1])} rows adding up to "
                    f"{int(expected[0])}, found {int(found[1])} rows adding up to {int(found[0])}")
    return problems


def _check_before_removing(conn, base_dir, counts_before):
    """Every check that must pass before a step that removes data may run."""
    return (_check_text_setting(conn, base_dir)
            + _check_row_counts(conn, counts_before)
            + _check_gear_was_kept(conn)
            + _check_stats_were_carried(conn))


# ------------------------------------------------------------------
# The upgrade
# ------------------------------------------------------------------

def _apply_schema_file(conn, base_dir):
    """Run setup_database.sql. Returns an error message, or '' when it ran."""
    path = os.path.join(base_dir, SCHEMA_FILENAME)
    if not os.path.exists(path):
        return f"{SCHEMA_FILENAME} is missing from {base_dir}. Copy it from the gateway kit."
    sql = _read_file(path)
    if _REMOVES_DATA.search(_strip_sql_comments(sql)):
        return f"{SCHEMA_FILENAME} contains a statement that removes data; it was not run."
    try:
        _run_sql(conn, sql)
    except mysql.connector.Error as err:
        return f"{SCHEMA_FILENAME} failed: {err}"
    return ""


def _give_tables_the_text_setting(conn, base_dir):
    """Change each gateway table that has another text setting to TEXT_SETTING. The
    database rewrites the table and keeps every row."""
    for table, setting in _tables_with_wrong_text_setting(conn, base_dir):
        started = time.monotonic()
        cur = conn.cursor()
        cur.execute(f"ALTER TABLE `{table}` CONVERT TO CHARACTER SET utf8mb4 "
                    f"COLLATE {TEXT_SETTING}")
        conn.commit()
        cur.close()
        _say(f"  text setting of {table}: {setting} -> {TEXT_SETTING} "
             f"({time.monotonic() - started:.1f} s)")


def _not_ready(reason, backup_path=""):
    """Print the NOT READY block and return the failure result."""
    _say("=" * 62)
    _say("NOT READY - the gateway will not serve.")
    _say(f"  Why: {reason}")
    _say("  After fixing the cause, start the gateway again; every finished")
    _say("  step is skipped on the next start. To go back instead: restore")
    _say("  a backup and put the previous gateway files back.")
    _say(f"  Instructions: {INSTRUCTIONS}")
    if backup_path:
        _say(f"  The gateway's own copy: {os.path.abspath(backup_path)}")
        _say("  (restore it with: python gateway.py --restore-backup <that file>)")
    _say("=" * 62)
    return False, 0, reason


def _run_upgrade(conn, db_config, gateway_version, base_dir, pending):
    """Upgrade an existing database: save the gateway's own copy when there
    is room for it, then change, check and clean up. Returns (ok, steps_run,
    message)."""
    backup_dir = os.path.join(base_dir, BACKUPS_DIRNAME)
    _announce_upgrade(pending, _tables_with_wrong_text_setting(conn, base_dir))

    backup_path = ""
    room, free, needed = _room_for_a_copy(conn, backup_dir)
    if room:
        backup_path = write_backup(conn, db_config, backup_dir, "before the upgrade")
        if not backup_path:
            return _not_ready("the gateway's copy could not be written. Nothing has been changed.")
    else:
        _say(f"No copy is saved first: {_megabytes(free)} free in "
             f"{os.path.abspath(base_dir)}, {_megabytes(needed)} wanted.")

    started = time.monotonic()
    counts_before = _row_counts(conn)

    error = _apply_schema_file(conn, base_dir)
    if error:
        return _not_ready(error, backup_path)

    try:
        _give_tables_the_text_setting(conn, base_dir)
    except mysql.connector.Error as err:
        return _not_ready(f"changing a table's text setting failed: {err}", backup_path)

    steps_run = 0
    checked = False
    for number, name, path in pending:
        sql = _read_file(path)
        if _REMOVES_DATA.search(_strip_sql_comments(sql)) and not checked:
            problems = _check_before_removing(conn, base_dir, counts_before)
            if problems:
                for problem in problems:
                    _say(f"  check failed: {problem}")
                return _not_ready(
                    f"{len(problems)} check(s) failed before step {number:04d}_{name}. "
                    f"Nothing was removed.", backup_path)
            _say("  checks passed: text setting, row counts, gear kept, stats carried over")
            checked = True
        step_started = time.monotonic()
        try:
            _run_sql(conn, sql)
        except mysql.connector.Error as err:
            return _not_ready(f"step {number:04d}_{name} failed: {err}", backup_path)
        _record_step(conn, number, name, gateway_version)
        steps_run += 1
        _say(f"  step {number:04d}_{name} done ({time.monotonic() - step_started:.1f} s)")

    problems = _check_text_setting(conn, base_dir)
    if not checked:
        problems += _check_row_counts(conn, counts_before)
    if problems:
        for problem in problems:
            _say(f"  check failed: {problem}")
        return _not_ready(f"{len(problems)} check(s) failed after the upgrade.", backup_path)

    _say(f"Upgrade finished in {time.monotonic() - started:.1f} s: {steps_run} step(s).")
    return True, steps_run, f"upgraded, {steps_run} step(s)"


def run_migrations(conn, db_config, gateway_version, base_dir=None):
    """Bring the database to this gateway's version. Returns (ok, steps_run,
    message); ok False means the gateway must not listen."""
    base_dir = base_dir or os.path.dirname(os.path.abspath(__file__))
    steps = _discover_steps(os.path.join(base_dir, MIGRATIONS_DIRNAME))
    highest_shipped = max((number for number, _, _ in steps), default=0)
    if highest_shipped != LAST_STEP_OF_THIS_GATEWAY:
        return _not_ready(
            f"the migrations folder is incomplete: its last step is {highest_shipped} and this "
            f"gateway needs steps up to {LAST_STEP_OF_THIS_GATEWAY}. Nothing has been changed. "
            f"Copy the whole gateway kit again, with its migrations folder.")
    if not os.path.exists(os.path.join(base_dir, SCHEMA_FILENAME)):
        return _not_ready(f"{SCHEMA_FILENAME} is missing from {base_dir}. Nothing has been "
                          f"changed. Copy the whole gateway kit again.")

    present = set(_table_names(conn)) & _gateway_tables(base_dir)

    # A database with none of the gateway's tables: create them and record
    # every step as done.
    if not present:
        error = _apply_schema_file(conn, base_dir)
        if error:
            return _not_ready(error)
        for number, name, _ in steps:
            _record_step(conn, number, name, gateway_version)
        problems = _check_text_setting(conn, base_dir)
        if problems:
            return _not_ready("; ".join(problems))
        _say("READY - new database created.")
        return True, 0, "new database created"

    if "players" not in present or "schema_migrations" not in present:
        return _not_ready(
            "this database holds some of the gateway's tables and not others "
            f"(found: {', '.join(sorted(present))}). Nothing has been changed. It looks like "
            "a restore that did not finish: restore the backup again.")

    recorded = _recorded_steps(conn)
    highest_recorded = max(recorded) if recorded else 0

    if highest_recorded > highest_shipped:
        return _not_ready(
            f"this database has had step {highest_recorded} and this gateway only knows steps "
            f"up to {highest_shipped}. The gateway files are older than the database. "
            f"Install the newer gateway, or restore the backup that matches these files.")

    if highest_recorded < LAST_STEP_OF_0_9_6:
        return _not_ready(
            "this database was last used with a gateway older than 0.9.6. Nothing has been "
            "changed. Install gateway 0.9.6, start it once so it upgrades the database, then "
            "install this gateway.")

    pending = [step for step in steps if step[0] not in recorded]
    if pending or _tables_with_wrong_text_setting(conn, base_dir):
        ok, steps_run, message = _run_upgrade(
            conn, db_config, gateway_version, base_dir, pending)
        if ok:
            _say("READY - the database is upgraded and checked.")
        return ok, steps_run, message

    # Nothing to upgrade.
    error = _apply_schema_file(conn, base_dir)
    if error:
        return _not_ready(error)
    problems = _check_text_setting(conn, base_dir)
    if problems:
        return _not_ready("; ".join(problems))
    _say(f"READY - database is current (step {highest_recorded}).")
    return True, 0, f"current at step {highest_recorded}"
