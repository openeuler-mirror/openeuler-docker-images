#!/usr/bin/env bash
set -Eeuo pipefail

PGDATA="${PGDATA:-/var/lib/pgsql/data}"
POSTGRES_USER="${POSTGRES_USER:-postgres}"
POSTGRES_DB="${POSTGRES_DB:-graph}"
export PGDATA

if [ ! -s "${PGDATA}/PG_VERSION" ]; then
    if [ -z "${POSTGRES_PASSWORD:-}" ] && [ "${POSTGRES_HOST_AUTH_METHOD:-}" != "trust" ]; then
        echo "POSTGRES_PASSWORD must be set for an uninitialized database" >&2
        exit 1
    fi

    pwfile="$(mktemp)"
    trap 'rm -f "${pwfile}"' EXIT
    printf '%s' "${POSTGRES_PASSWORD:-}" > "${pwfile}"
    chmod 0600 "${pwfile}"

    if [ "${POSTGRES_HOST_AUTH_METHOD:-}" = "trust" ]; then
        initdb -D "${PGDATA}" --username="${POSTGRES_USER}" --encoding=UTF8 --locale=C \
            --auth-local=trust --auth-host=trust
    else
        initdb -D "${PGDATA}" --username="${POSTGRES_USER}" --encoding=UTF8 --locale=C \
            --pwfile="${pwfile}" --auth-local=trust --auth-host=scram-sha-256
    fi
    rm -f "${pwfile}"
    trap - EXIT

    echo "listen_addresses = '*'" >> "${PGDATA}/postgresql.conf"

    mkdir -p /var/run/postgresql
    pg_ctl -D "${PGDATA}" -o "-c listen_addresses='' -c unix_socket_directories=/var/run/postgresql -c shared_preload_libraries=pg_cron,graph -c cron.database_name=${POSTGRES_DB}" -w start

    if [ "${POSTGRES_DB}" != "postgres" ]; then
        createdb -h /var/run/postgresql -U "${POSTGRES_USER}" "${POSTGRES_DB}"
    fi

    for f in /docker-entrypoint-initdb.d/*; do
        [ -e "${f}" ] || continue
        case "${f}" in
            *.sql)
                psql -h /var/run/postgresql -U "${POSTGRES_USER}" -d "${POSTGRES_DB}" \
                    -v ON_ERROR_STOP=1 -f "${f}"
                ;;
            *.sh)
                if [ -x "${f}" ]; then
                    "${f}"
                else
                    . "${f}"
                fi
                ;;
        esac
    done

    pg_ctl -D "${PGDATA}" -m fast -w stop
fi

exec "$@"
