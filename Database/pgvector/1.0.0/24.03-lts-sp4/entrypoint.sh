#!/usr/bin/env bash
set -Eeo pipefail

export PGDATA="${PGDATA:-/var/lib/pgsql/data}"

file_env() {
    local var="$1"
    local fileVar="${var}_FILE"
    local def="${2:-}"
    if [ "${!var:-}" ] && [ "${!fileVar:-}" ]; then
        echo >&2 "error: both $var and $fileVar are set (but are exclusive)"
        exit 1
    fi
    local val="$def"
    if [ "${!var:-}" ]; then
        val="${!var}"
    elif [ "${!fileVar:-}" ]; then
        val="$(< "${!fileVar}")"
    fi
    export "$var"="$val"
    unset "$fileVar"
}

if [ "$(id -u)" = '0' ]; then
    mkdir -p "$PGDATA" /var/run/postgresql /docker-entrypoint-initdb.d
    chown -R postgres:postgres "$PGDATA" /var/run/postgresql /docker-entrypoint-initdb.d
    exec /usr/sbin/chroot --userspec=postgres:postgres / "$BASH_SOURCE" "$@"
fi

if [ "${1:0:1}" = '-' ]; then
    set -- postgres "$@"
fi

file_env POSTGRES_PASSWORD
file_env POSTGRES_USER postgres
file_env POSTGRES_DB "$POSTGRES_USER"
file_env POSTGRES_INITDB_ARGS
file_env POSTGRES_HOST_AUTH_METHOD

if [ "$1" = 'postgres' ]; then
    if [ ! -s "$PGDATA/PG_VERSION" ]; then
        auth_method="${POSTGRES_HOST_AUTH_METHOD:-}"
        if [ -z "$auth_method" ]; then
            if [ -n "${POSTGRES_PASSWORD:-}" ]; then
                auth_method='scram-sha-256'
            else
                auth_method='trust'
            fi
        fi
        if [ -z "${POSTGRES_PASSWORD:-}" ] && [ "$auth_method" != 'trust' ]; then
            echo >&2 'error: database is uninitialized and superuser password is not specified'
            exit 1
        fi
        initdb_args=(--username="$POSTGRES_USER" --auth-host="$auth_method" --auth-local=trust)
        if [ -n "${POSTGRES_PASSWORD:-}" ]; then
            pwfile="$(mktemp)"
            chmod 600 "$pwfile"
            printf '%s' "$POSTGRES_PASSWORD" > "$pwfile"
            initdb_args+=(--pwfile="$pwfile")
        fi
        if [ -n "${POSTGRES_INITDB_ARGS:-}" ]; then
            read -r -a extra_args <<< "$POSTGRES_INITDB_ARGS"
            initdb_args+=("${extra_args[@]}")
        fi
        initdb "${initdb_args[@]}"
        if [ -n "${POSTGRES_PASSWORD:-}" ]; then
            rm -f "$pwfile"
        fi
        printf "\nlisten_addresses = '*'\n" >> "$PGDATA/postgresql.conf"
        printf "host all all all %s\n" "$auth_method" >> "$PGDATA/pg_hba.conf"
        pg_ctl -D "$PGDATA" -o "-c listen_addresses='' -p ${PGPORT:-5432}" -w start
        export PGPASSWORD="${POSTGRES_PASSWORD:-}"
        if [ -n "${POSTGRES_DB:-}" ] && [ "$POSTGRES_DB" != 'postgres' ]; then
            createdb -h /var/run/postgresql --username "$POSTGRES_USER" "$POSTGRES_DB"
        fi
        for f in /docker-entrypoint-initdb.d/*; do
            case "$f" in
                *.sh)
                    if [ -x "$f" ]; then "$f"; else . "$f"; fi
                    ;;
                *.sql)
                    psql -h /var/run/postgresql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$f"
                    ;;
                *.sql.gz)
                    gzip -dc "$f" | psql -h /var/run/postgresql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB"
                    ;;
            esac
        done
        pg_ctl -D "$PGDATA" -m fast -w stop
        unset PGPASSWORD
    fi
fi

exec "$@"
