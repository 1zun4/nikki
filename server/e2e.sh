#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: e2e.sh start NETWORK open|invite [PUBLIC_HOST] | search FOLDER | stop" >&2
  exit 2
}

db=nikki-e2e-db
server=nikki-e2e-server
root=$(cd "$(dirname "$0")/.." && pwd)

case "${1:-}" in
  start)
    network=${2:?$(usage)}
    sign_up=${3:?$(usage)}
    public_host=${4:-'$(hostname -i):8080'}
    docker rm -f "$server" "$db" >/dev/null 2>&1 || true
    password=$(openssl rand -hex 16)
    docker run -d --name "$db" --network "$network" --memory 1g --memory-swap 1g \
      -e MARIADB_ROOT_PASSWORD="$password" -e MARIADB_DATABASE=nikki mariadb:11.8 >/dev/null
    for _ in $(seq 60); do
      docker exec "$db" healthcheck.sh --connect --innodb_initialized >/dev/null 2>&1 && break
      sleep 1
    done
    [ "$network" = host ] && db_host=127.0.0.1 || db_host=$db
    docker run -d --name "$server" --network "$network" --memory 256m --memory-swap 256m \
      -e DATABASE_URL="mysql://root:$password@$db_host/nikki" -e SIGN_UP="$sign_up" \
      -e DELETED_ACCOUNTS=/data/deleted-accounts --entrypoint sh nikki-server \
      -c "PUBLIC_HOST=$public_host exec nikki-server" >/dev/null
    for _ in $(seq 30); do
      docker logs "$server" 2>&1 | grep -q listening && break
      sleep 1
    done
    address=http://$(docker exec "$server" sh -c "echo $public_host")
    echo "NIKKI_TEST_SERVER=$address" | tee "$root/.patrol.env"
    if [ "$sign_up" = invite ]; then
      codes=$(for _ in 1 2; do docker exec "$server" nikki-server invite 2>/dev/null; done | paste -sd,)
      echo "NIKKI_TEST_INVITATIONS=$codes" | tee -a "$root/.patrol.env"
    fi
    ;;
  search)
    traces=${2:?$(usage)}
    docker exec "$db" sh -c \
      'mariadb-dump -uroot -p"$MARIADB_ROOT_PASSWORD" --hex-blob nikki' > "$traces/database.txt"
    docker logs "$server" > "$traces/log.txt" 2>&1
    for place in database traffic; do
      grep -qiFf "$traces/public.txt" "$traces/$place.txt" || {
        echo "the public key is missing in $place, so nothing would be found" >&2
        exit 1
      }
    done
    if grep -iFnf "$traces/secrets.txt" "$traces"/{database,log,traffic}.txt; then
      echo "a secret left the phone" >&2
      exit 1
    fi
    if [ -f "$traces/tokens.txt" ] && grep -iFnf "$traces/tokens.txt" "$traces"/{database,log}.txt; then
      echo "a session token appeared in database or log" >&2
      exit 1
    fi
    echo "no secret in database, log and traffic"
    ;;
  stop)
    docker rm -f "$server" "$db" >/dev/null
    rm -f "$root/.patrol.env"
    ;;
  *) usage ;;
esac
