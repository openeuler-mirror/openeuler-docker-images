#!/bin/bash
#
# KunpengTest functional test for FastDFS.
#
# CI runs this file inside the image under test with `--entrypoint bash` and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# FastDFS server binaries expose their real semantic version through the
# libserverframe option parser: `fdfs_trackerd -V` / `fdfs_storaged -V` print
# "<prog> V<major>.<minor>.<patch>" (libserverframe V1.2.x src/sf_util.c,
# sf_parse_daemon_mode_and_action_ex). That value comes from
# common/fdfs_global.c (g_fdfs_version) compiled into the binary.
#
# The second case starts a minimal single-node tracker + storage cluster in a
# temporary directory and exercises the real FastDFS upload/download/file-info/
# delete protocol with the client tools installed by `./make.sh install`.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
TRACKER_CONF=""
STORAGE_CONF=""
TRACKER_STARTED=0
STORAGE_STARTED=0

cleanup() {
    if [ "${STORAGE_STARTED}" -eq 1 ] && [ -n "${STORAGE_CONF}" ]; then
        fdfs_storaged "${STORAGE_CONF}" stop >/dev/null 2>&1 || true
    fi
    if [ "${TRACKER_STARTED}" -eq 1 ] && [ -n "${TRACKER_CONF}" ]; then
        fdfs_trackerd "${TRACKER_CONF}" stop >/dev/null 2>&1 || true
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local bin out ver

    for bin in fdfs_trackerd fdfs_storaged; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            echo "FAIL: ${bin} is not present in the image"
            return 1
        fi
        out="$("${bin}" -V 2>&1)"
        ver="$(printf '%s\n' "${out}" | sed -n "s/^${bin} V//p" | head -n 1)"
        if [ "${ver}" != "${EXPECTED_VERSION}" ]; then
            echo "FAIL: ${bin} reports version '${ver}', expected '${EXPECTED_VERSION}'"
            return 1
        fi
    done

    echo "PASS: fdfs_trackerd and fdfs_storaged report version ${EXPECTED_VERSION}"
    return 0
}

test_file_roundtrip() {
    local bin cfg ip i out fid rc payload downloaded size
    local group tracker_port storage_port

    for bin in fdfs_trackerd fdfs_storaged fdfs_monitor fdfs_upload_file \
               fdfs_download_file fdfs_file_info fdfs_delete_file; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            echo "FAIL: required FastDFS tool ${bin} is not present in the image"
            return 1
        fi
    done

    for cfg in /etc/fdfs/tracker.conf /etc/fdfs/storage.conf /etc/fdfs/client.conf; do
        if [ ! -f "${cfg}" ]; then
            echo "FAIL: missing FastDFS config ${cfg}"
            return 1
        fi
    done

    # Storage refuses a loopback tracker address, so use the container's
    # non-loopback address (Docker registers it in /etc/hosts).
    ip="$(awk '$1 !~ /^127\./ && $1 !~ /:/ && NF >= 2 {print $1; exit}' /etc/hosts)"
    if [ -z "${ip}" ]; then
        echo "FAIL: could not determine a non-loopback local IP for the cluster"
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    TRACKER_CONF="${WORKDIR}/tracker.conf"
    STORAGE_CONF="${WORKDIR}/storage.conf"
    cp /etc/fdfs/tracker.conf "${TRACKER_CONF}"
    cp /etc/fdfs/storage.conf "${STORAGE_CONF}"
    cp /etc/fdfs/client.conf "${WORKDIR}/client.conf"

    group="$(sed -n 's/^group_name *= *//p' "${STORAGE_CONF}" | head -n 1)"
    [ -n "${group}" ] || group="group1"
    tracker_port="$(sed -n 's/^port *= *//p' "${TRACKER_CONF}" | head -n 1)"
    [ -n "${tracker_port}" ] || tracker_port=22122
    storage_port="$(sed -n 's/^port *= *//p' "${STORAGE_CONF}" | head -n 1)"
    [ -n "${storage_port}" ] || storage_port=23000

    printf 'tracker_server = %s:%s\n' "${ip}" "${tracker_port}" > "${WORKDIR}/tracker_servers.conf"

    sed -i \
        -e "s|^base_path *=.*|base_path = ${WORKDIR}/tracker|" \
        -e "s|^static_tracker_servers *=.*|static_tracker_servers = false|" \
        -e "s|^reserved_storage_space *=.*|reserved_storage_space = 0|" \
        "${TRACKER_CONF}"
    sed -i \
        -e "s|^base_path *=.*|base_path = ${WORKDIR}/storage|" \
        -e "s|^store_path0 *=.*|store_path0 = ${WORKDIR}/storage|" \
        "${STORAGE_CONF}"
    sed -i \
        -e "s|^base_path *=.*|base_path = ${WORKDIR}/client|" \
        -e "s|^connect_timeout *=.*|connect_timeout = 2|" \
        -e "s|^network_timeout *=.*|network_timeout = 5|" \
        "${WORKDIR}/client.conf"

    mkdir -p "${WORKDIR}/tracker" "${WORKDIR}/storage" "${WORKDIR}/client"

    if ! fdfs_trackerd "${TRACKER_CONF}" start >/dev/null 2>&1; then
        echo "FAIL: fdfs_trackerd failed to start"
        return 1
    fi
    TRACKER_STARTED=1

    for ((i = 0; i < 30; i++)); do
        if (echo > "/dev/tcp/${ip}/${tracker_port}") >/dev/null 2>&1; then
            break
        fi
        sleep 1
    done
    if ! (echo > "/dev/tcp/${ip}/${tracker_port}") >/dev/null 2>&1; then
        echo "FAIL: tracker did not listen on ${ip}:${tracker_port} within 30s"
        return 1
    fi

    if ! fdfs_storaged "${STORAGE_CONF}" start >/dev/null 2>&1; then
        echo "FAIL: fdfs_storaged failed to start"
        return 1
    fi
    STORAGE_STARTED=1

    out=""
    for ((i = 0; i < 30; i++)); do
        out="$(fdfs_monitor "${WORKDIR}/client.conf" 2>&1)"
        case "${out}" in
            *ACTIVE*) break ;;
        esac
        sleep 1
    done
    case "${out}" in
        *ACTIVE*) ;;
        *)
            echo "FAIL: storage server did not become ACTIVE within 30s"
            return 1
            ;;
    esac

    payload="FastDFS functional test payload $$"
    printf '%s\n' "${payload}" > "${WORKDIR}/hello.txt"

    fid="$(fdfs_upload_file "${WORKDIR}/client.conf" "${WORKDIR}/hello.txt" 2>/dev/null)"
    rc=$?
    if [ "${rc}" -ne 0 ] || [ -z "${fid}" ]; then
        echo "FAIL: upload failed (rc=${rc})"
        return 1
    fi
    case "${fid}" in
        "${group}/M00/"*) ;;
        *)
            echo "FAIL: upload returned unexpected file id '${fid}'"
            return 1
            ;;
    esac

    if ! fdfs_download_file "${WORKDIR}/client.conf" "${fid}" \
            "${WORKDIR}/downloaded.txt" >/dev/null 2>&1; then
        echo "FAIL: download failed for '${fid}'"
        return 1
    fi
    downloaded="$(cat "${WORKDIR}/downloaded.txt" 2>/dev/null)"
    if [ "${downloaded}" != "${payload}" ]; then
        echo "FAIL: downloaded content does not match uploaded content"
        return 1
    fi

    size="$(wc -c < "${WORKDIR}/hello.txt")"
    out="$(fdfs_file_info "${WORKDIR}/client.conf" "${fid}" 2>&1)"
    case "${out}" in
        *"file size: ${size}"*) ;;
        *)
            echo "FAIL: file info did not report size ${size} for '${fid}'"
            return 1
            ;;
    esac

    if ! fdfs_delete_file "${WORKDIR}/client.conf" "${fid}" >/dev/null 2>&1; then
        echo "FAIL: delete failed for '${fid}'"
        return 1
    fi

    echo "PASS: uploaded, downloaded, verified and deleted file '${fid}'"
    return 0
}

main() {
    local failures=0

    test_version       || failures=$((failures + 1))
    test_file_roundtrip || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
