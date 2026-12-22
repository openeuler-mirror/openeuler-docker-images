#!/bin/sh
set -eu

if [ ! -d "/run/clamav" ]; then
    install -d -g clamav -m 775 -o clamav "/run/clamav"
fi

install -d -g clamav -m 755 -o clamav "/var/log/clamav"
chown -R clamav:clamav /var/lib/clamav

env | grep "^CLAMD_CONF_" | while IFS="=" read -r KEY VALUE; do
    TRIMMED="${KEY#CLAMD_CONF_}"
    if grep -q "^#${TRIMMED} " /etc/clamav/clamd.conf; then
        sed -i "s|^#${TRIMMED} .*|${TRIMMED} ${VALUE}|" /etc/clamav/clamd.conf
    else
        printf '%s %s\n' "${TRIMMED}" "${VALUE}" >> /etc/clamav/clamd.conf
    fi
done

env | grep "^FRESHCLAM_CONF_" | while IFS="=" read -r KEY VALUE; do
    TRIMMED="${KEY#FRESHCLAM_CONF_}"
    if grep -q "^#${TRIMMED} " /etc/clamav/freshclam.conf; then
        sed -i "s|^#${TRIMMED} .*|${TRIMMED} ${VALUE}|" /etc/clamav/freshclam.conf
    else
        printf '%s %s\n' "${TRIMMED}" "${VALUE}" >> /etc/clamav/freshclam.conf
    fi
done

if [ "${#}" -gt 0 ] && \
   [ "${1#-}" = "${1}" ] && \
   command -v "${1}" >/dev/null 2>&1; then
    CLAMAV_NO_CLAMD="true" exec "${@}"
fi

if [ "${#}" -ge 1 ] && \
   [ "${1#-}" != "${1}" ]; then
    exec clamd "${@}"
fi

if [ ! -f "/var/lib/clamav/main.cvd" ] && [ ! -f "/var/lib/clamav/main.cld" ]; then
    echo "Updating initial database"
    sed -e 's|^\(TestDatabases \)|\#\1|' \
        -e '$a TestDatabases no' \
        -e 's|^\(NotifyClamd \)|\#\1|' \
        /etc/clamav/freshclam.conf > /tmp/freshclam_initial.conf
    freshclam --foreground --stdout --config-file=/tmp/freshclam_initial.conf
    rm -f /tmp/freshclam_initial.conf
fi

if [ "${CLAMAV_NO_FRESHCLAMD:-false}" != "true" ]; then
    echo "Starting Freshclamd"
    freshclam \
        --checks="${FRESHCLAM_CHECKS:-1}" \
        --daemon \
        --foreground \
        --stdout \
        --user="clamav" \
        --config-file=/etc/clamav/freshclam.conf &
fi

if [ "${CLAMAV_NO_CLAMD:-false}" != "true" ]; then
    echo "Starting ClamAV"
    rm -f /tmp/clamd.sock /run/clamav/clamd.sock
    exec clamd --foreground --config-file=/etc/clamav/clamd.conf
fi

exec tail -f /dev/null
