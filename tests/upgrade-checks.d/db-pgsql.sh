#!/bin/bash
# db-pgsql.sh: the PostgreSQL checks of the upgrade test (decision 0090),
# run inside the node: a login of postgres with the db secret over TCP
# (read from /etc/keel/secrets/db_password, never printed), then a write
# and its read back on the socket, in a scratch table that the check
# removes. Each line: pass|fail, check, detail.
r() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
got=$(PGPASSWORD="$(cat /etc/keel/secrets/db_password)" psql -h 127.0.0.1 -U postgres -d postgres -Atc 'SELECT 1' 2>&1)
[ "$got" = 1 ] && r pass login "postgres over TCP" || r fail login "postgres over TCP: ${got:0:80}"
v="keel-upgrade-check-$(date +%s)-$$"
got=$(runuser -u postgres -- psql -d postgres -v ON_ERROR_STOP=1 -Atq \
    -c "CREATE TABLE keel_upgrade_check (v text PRIMARY KEY)" \
    -c "INSERT INTO keel_upgrade_check VALUES ('$v')" \
    -c "SELECT v FROM keel_upgrade_check" 2>&1)
[ "$got" = "$v" ] && r pass write "insert and read back" || r fail write "${got:0:80}"
runuser -u postgres -- psql -d postgres -Atqc 'DROP TABLE IF EXISTS keel_upgrade_check' 2>&1 \
    && r pass write-cleanup "dropped" || r fail write-cleanup "cannot drop keel_upgrade_check"
