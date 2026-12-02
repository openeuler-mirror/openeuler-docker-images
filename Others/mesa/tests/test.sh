#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
PROBE_PID=""
WATCHDOG_PID=""

cleanup() {
    [ -n "${PROBE_PID}" ] && kill "${PROBE_PID}" 2>/dev/null
    [ -n "${WATCHDOG_PID}" ] && kill "${WATCHDOG_PID}" 2>/dev/null
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

mesa_pc_path() {
    printf '%s\n' "/usr/local/lib64/pkgconfig:/usr/local/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
}

mesa_libdir() {
    PKG_CONFIG_PATH="$(mesa_pc_path)" pkg-config --variable=libdir gbm 2>/dev/null
}

test_version() {
    local out
    out="$(PKG_CONFIG_PATH="$(mesa_pc_path)" pkg-config --modversion gbm 2>&1 || true)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: gbm package metadata reports Mesa version %s\n' "${out}"
        return 0
    fi
    printf 'FAIL: expected Mesa gbm version %s, got <%s>\n' "${EXPECTED_VERSION}" \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

test_render() {
    local src bin out err log marker libdir line glver pixel rc
    local r g b a rd gd bd ad

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/mesa-test.XXXXXX")" || {
        printf 'FAIL: unable to create temporary directory\n'
        return 1
    }
    src="${WORKDIR}/probe.c"
    bin="${WORKDIR}/probe"
    out="${WORKDIR}/probe.out"
    err="${WORKDIR}/probe.err"
    log="${WORKDIR}/compile.log"
    marker="${WORKDIR}/timeout.marker"

    libdir="$(mesa_libdir)"
    if [ -z "${libdir}" ] || [ ! -d "${libdir}/dri" ]; then
        printf 'FAIL: unable to locate Mesa installation from gbm.pc (libdir=<%s>)\n' "${libdir}"
        return 1
    fi

    cat > "${src}" <<'C_EOF'
#include <stdio.h>
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES2/gl2.h>

#ifndef EGL_PLATFORM_SURFACELESS_MESA
#define EGL_PLATFORM_SURFACELESS_MESA 0x31DD
#endif

int main(void) {
    PFNEGLGETPLATFORMDISPLAYEXTPROC getPlatformDisplay;
    EGLDisplay dpy;
    EGLint major = 0, minor = 0;
    EGLint cfg_attrs[] = {
        EGL_SURFACE_TYPE, EGL_PBUFFER_BIT,
        EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
        EGL_RED_SIZE, 8, EGL_GREEN_SIZE, 8,
        EGL_BLUE_SIZE, 8, EGL_ALPHA_SIZE, 8,
        EGL_NONE
    };
    EGLint pb_attrs[] = { EGL_WIDTH, 8, EGL_HEIGHT, 8, EGL_NONE };
    EGLint ctx_attrs[] = { EGL_CONTEXT_CLIENT_VERSION, 2, EGL_NONE };
    EGLConfig cfg;
    EGLSurface surf;
    EGLContext ctx;
    EGLint n = 0;
    unsigned char px[4] = { 0, 0, 0, 0 };

    getPlatformDisplay = (PFNEGLGETPLATFORMDISPLAYEXTPROC)
        eglGetProcAddress("eglGetPlatformDisplayEXT");
    if (getPlatformDisplay == NULL) {
        fprintf(stderr, "eglGetPlatformDisplayEXT unavailable\n");
        return 2;
    }
    dpy = getPlatformDisplay(EGL_PLATFORM_SURFACELESS_MESA,
                             EGL_DEFAULT_DISPLAY, NULL);
    if (dpy == EGL_NO_DISPLAY) {
        fprintf(stderr, "no EGL display\n");
        return 3;
    }
    if (!eglInitialize(dpy, &major, &minor)) {
        fprintf(stderr, "eglInitialize failed 0x%x\n", eglGetError());
        return 4;
    }
    if (!eglBindAPI(EGL_OPENGL_ES_API)) {
        fprintf(stderr, "eglBindAPI failed 0x%x\n", eglGetError());
        return 5;
    }
    if (!eglChooseConfig(dpy, cfg_attrs, &cfg, 1, &n) || n < 1) {
        fprintf(stderr, "eglChooseConfig failed 0x%x\n", eglGetError());
        return 6;
    }
    surf = eglCreatePbufferSurface(dpy, cfg, pb_attrs);
    if (surf == EGL_NO_SURFACE) {
        fprintf(stderr, "eglCreatePbufferSurface failed 0x%x\n", eglGetError());
        return 7;
    }
    ctx = eglCreateContext(dpy, cfg, EGL_NO_CONTEXT, ctx_attrs);
    if (ctx == EGL_NO_CONTEXT) {
        fprintf(stderr, "eglCreateContext failed 0x%x\n", eglGetError());
        return 8;
    }
    if (!eglMakeCurrent(dpy, surf, surf, ctx)) {
        fprintf(stderr, "eglMakeCurrent failed 0x%x\n", eglGetError());
        return 9;
    }
    printf("GL_VERSION=%s\n", glGetString(GL_VERSION));
    glClearColor(0.25f, 0.50f, 0.75f, 1.0f);
    glClear(GL_COLOR_BUFFER_BIT);
    glReadPixels(0, 0, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, px);
    printf("PIXEL=%u,%u,%u,%u\n", px[0], px[1], px[2], px[3]);

    eglMakeCurrent(dpy, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
    eglDestroyContext(dpy, ctx);
    eglDestroySurface(dpy, surf);
    eglTerminate(dpy);
    return 0;
}
C_EOF

    if ! gcc -O2 -o "${bin}" "${src}" -lEGL -lGLESv2 2>"${log}"; then
        printf 'FAIL: unable to compile EGL/GLES probe: %s\n' \
            "$(printf '%s' "$(cat "${log}")" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    env LD_LIBRARY_PATH="${libdir}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}" \
        LIBGL_DRIVERS_PATH="${libdir}/dri" \
        GALLIUM_DRIVER=softpipe \
        LIBGL_ALWAYS_SOFTWARE=1 \
        "${bin}" >"${out}" 2>"${err}" &
    PROBE_PID=$!
    (
        sleep 30
        : > "${marker}"
        kill -TERM "${PROBE_PID}" 2>/dev/null
        sleep 1
        kill -KILL "${PROBE_PID}" 2>/dev/null
    ) &
    WATCHDOG_PID=$!

    wait "${PROBE_PID}"
    rc=$?
    PROBE_PID=""
    kill "${WATCHDOG_PID}" 2>/dev/null
    wait "${WATCHDOG_PID}" 2>/dev/null
    WATCHDOG_PID=""

    if [ -f "${marker}" ]; then
        printf 'FAIL: EGL/GLES probe did not finish within 30 seconds\n'
        return 1
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: EGL/GLES probe exited %s: %s\n' "${rc}" \
            "$(printf '%s' "$(cat "${err}")" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    glver=""
    pixel=""
    while IFS= read -r line; do
        case "${line}" in
            GL_VERSION=*) glver="${line#GL_VERSION=}" ;;
            PIXEL=*) pixel="${line#PIXEL=}" ;;
        esac
    done < "${out}"

    if [ -z "${glver}" ] || [ -z "${pixel}" ]; then
        printf 'FAIL: probe did not report GL_VERSION and PIXEL: %s\n' \
            "$(printf '%s' "$(cat "${out}")" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
    if [[ "${glver}" != *"Mesa ${EXPECTED_VERSION}"* ]]; then
        printf 'FAIL: runtime GL_VERSION <%s> does not report Mesa %s\n' \
            "${glver}" "${EXPECTED_VERSION}"
        return 1
    fi

    IFS=',' read -r r g b a <<< "${pixel}"
    if ! [[ "${r}" =~ ^[0-9]+$ && "${g}" =~ ^[0-9]+$ && \
            "${b}" =~ ^[0-9]+$ && "${a}" =~ ^[0-9]+$ ]]; then
        printf 'FAIL: malformed rendered pixel <%s>\n' "${pixel}"
        return 1
    fi

    rd=$(( r > 64 ? r - 64 : 64 - r ))
    gd=$(( g > 128 ? g - 128 : 128 - g ))
    bd=$(( b > 191 ? b - 191 : 191 - b ))
    ad=$(( a > 255 ? a - 255 : 255 - a ))
    if [ "${rd}" -le 1 ] && [ "${gd}" -le 1 ] && \
       [ "${bd}" -le 1 ] && [ "${ad}" -le 1 ]; then
        printf 'PASS: EGL/GLES clear/readback rendered expected pixel %s via %s\n' \
            "${pixel}" "${glver}"
        return 0
    fi
    printf 'FAIL: rendered pixel %s is not 64,128,191,255 (tolerance 1) via %s\n' \
        "${pixel}" "${glver}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_render  || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
