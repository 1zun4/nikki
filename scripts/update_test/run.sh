#!/bin/bash
set -euo pipefail

previous=$1
new=$2
app=net.ccbluex.nikki
database=/data/data/$app/databases/app_database.db

start() {
  adb shell am start -W -n "$app/com.deliacheminot.mona.MainActivity"
  sleep 20
  adb shell pidof "$app" || { echo "Nikki is not running"; exit 1; }
}

tables() {
  sqlite3 "$1" "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name NOT IN ('android_metadata', 'nikki_schema')"
}

adb root
adb wait-for-device
adb install "$previous"
start
adb shell am force-stop "$app"
adb pull "$database" before.db
for table in $(tables before.db); do
  if [ -f "$(dirname "$0")/$table.sql" ]; then
    sqlite3 before.db ".bail on" ".read $(dirname "$0")/$table.sql"
  fi
done
for table in $(tables before.db); do
  for column in $(sqlite3 before.db "SELECT name FROM pragma_table_info('$table')"); do
    if [ -f "$(dirname "$0")/$table.$column.sql" ]; then
      sqlite3 before.db ".bail on" ".read $(dirname "$0")/$table.$column.sql"
    fi
  done
done
owner=$(adb shell stat -c %U:%G "$database" | tr -d '\r')
adb shell rm -f "$database*"
adb push before.db "$database"
adb shell "chown $owner $database && chmod 660 $database && restorecon $database"
start
adb shell am force-stop "$app"
adb pull "$database" before.db

adb logcat -c
adb install -r "$new"
start
adb exec-out screencap -p > after.png
start
adb shell am force-stop "$app"
adb pull "$database" after.db

if adb logcat -d -s AndroidRuntime:E | grep -A 12 "FATAL EXCEPTION"; then exit 1; fi
sqlite3 after.db "PRAGMA integrity_check"
for table in $(tables before.db); do
  columns=$(sqlite3 before.db "SELECT group_concat(name) FROM pragma_table_info('$table')")
  rows=$(sqlite3 before.db "SELECT count(*) FROM $table")
  lost=$(sqlite3 after.db "ATTACH 'before.db' AS before" "SELECT count(*) FROM (SELECT $columns FROM before.$table EXCEPT SELECT $columns FROM main.$table)")
  echo "$table: $rows rows, $lost lost or changed"
  [ "$lost" = 0 ] || exit 1
done
