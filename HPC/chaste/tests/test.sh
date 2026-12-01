#!/bin/bash

EXPECTED_VERSION="${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# Chaste is not a long-running service and ships no CLI launcher: the image is
# a compiled SDK (source tree at /opt/chaste, CMake build at /opt/chaste/build,
# shared libraries libchaste_*.so).  --entrypoint bash means no Chaste code is
# running on entry, and the only way to exercise Chaste's real functionality is
# to compile and run a small program against the built libraries.  The final
# image retains the full toolchain (cmake, make, gcc-c++), so this is the
# documented "user project" workflow from https://chaste.github.io/docs/.

CHASTE_SRC="/opt/chaste"
CHASTE_BUILD="/opt/chaste/build"
WORKDIR=""
SMOKE_BIN=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

write_smoke_source() {
    cat > "${WORKDIR}/chaste_smoke.cpp" <<'CPP_EOF'
#include <iostream>
#include <vector>
#include <cmath>

#include "Version.hpp"
#include "AbstractOdeSystem.hpp"
#include "EulerIvpOdeSolver.hpp"
#include "OdeSolution.hpp"

/*
 * A minimal ODE system: dy/dt = -y, whose analytic solution is y(t) = e^{-t}.
 * This exercises Chaste's ode component (AbstractOdeSystem + EulerIvpOdeSolver).
 */
class ExponentialDecayOde : public AbstractOdeSystem
{
public:
    ExponentialDecayOde() : AbstractOdeSystem(1)
    {}

    void EvaluateYDerivatives(double /*time*/,
                              const std::vector<double>& rY,
                              std::vector<double>& rDY)
    {
        rDY[0] = -rY[0];
    }
};

int main()
{
    // ChasteBuildInfo is the authoritative, build-time-compiled version source;
    // the major/minor numbers come from `project(Chaste VERSION 2026.1)` in the
    // upstream CMakeLists.txt (see global/src/Version.cpp.in).
    std::cout << "VERSION "
              << ChasteBuildInfo::GetMajorReleaseNumber() << "."
              << ChasteBuildInfo::GetMinorReleaseNumber() << std::endl;

    ExponentialDecayOde ode_system;
    EulerIvpOdeSolver solver;
    std::vector<double> initial_condition(1, 1.0);

    // Solve from t=0 to t=1 with dt=0.001, sampling every step.
    OdeSolution solution = solver.Solve(&ode_system, initial_condition,
                                        0.0, 1.0, 0.001, 0.001);

    const std::vector<std::vector<double> >& r_solutions = solution.rGetSolutions();
    if (r_solutions.empty())
    {
        std::cout << "ODE_FAIL no solution values produced" << std::endl;
        return 1;
    }

    double y_final = r_solutions.back()[0];
    double y_analytic = std::exp(-1.0);

    if (std::fabs(y_final - y_analytic) < 1e-3)
    {
        std::cout << "ODE_OK " << y_final << std::endl;
        return 0;
    }

    std::cout << "ODE_FAIL final=" << y_final
              << " analytic=" << y_analytic << std::endl;
    return 1;
}
CPP_EOF

    cat > "${WORKDIR}/CMakeLists.txt" <<'CMAKE_EOF'
cmake_minimum_required(VERSION 3.16.3)
project(chaste_smoke CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Chaste REQUIRED COMPONENTS ode)

include_directories(${Chaste_INCLUDE_DIRS} ${Chaste_THIRD_PARTY_INCLUDE_DIRS})

add_executable(chaste_smoke chaste_smoke.cpp)
target_link_libraries(chaste_smoke ${Chaste_LIBRARIES} ${Chaste_THIRD_PARTY_LIBRARIES})
CMAKE_EOF
}

# Compile the smoke program once against the built Chaste tree.  Uses the
# CMake config exported by the Chaste build (ChasteConfig.cmake in
# ${CHASTE_BUILD}) so that the exact include directories and third-party
# libraries are taken from the image's own build metadata.
build_smoke() {
    if [ -n "${SMOKE_BIN}" ] && [ -x "${SMOKE_BIN}" ]; then
        return 0
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/chaste-smoke.XXXXXX")"
    write_smoke_source

    if ! cmake -S "${WORKDIR}" -B "${WORKDIR}/build" \
               -DChaste_DIR="${CHASTE_BUILD}" \
               >"${WORKDIR}/cmake.log" 2>&1; then
        return 1
    fi
    if ! cmake --build "${WORKDIR}/build" \
               >"${WORKDIR}/build.log" 2>&1; then
        return 1
    fi

    SMOKE_BIN="${WORKDIR}/build/chaste_smoke"
    if [ ! -x "${SMOKE_BIN}" ]; then
        return 1
    fi
    return 0
}

test_version() {
    local out version_line

    out="$("${SMOKE_BIN}" 2>&1)" || true
    version_line="$(printf '%s\n' "${out}" | grep '^VERSION ' | head -n 1)"

    if [ "${version_line}" = "VERSION ${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact Chaste version %s (reported by ChasteBuildInfo)\n' "${EXPECTED_VERSION}"
        return 0
    fi

    printf 'FAIL: expected version "VERSION %s", got "%s"\n' \
        "${EXPECTED_VERSION}" "${version_line}"
    return 1
}

test_core_function() {
    local out

    out="$("${SMOKE_BIN}" 2>&1)" || true

    if printf '%s\n' "${out}" | grep -q '^ODE_OK '; then
        printf 'PASS: solved dy/dt=-y to y(1)=e^-1 with EulerIvpOdeSolver\n'
        return 0
    fi

    printf 'FAIL: ODE solve did not succeed: %s\n' "${out}"
    return 1
}

main() {
    if ! build_smoke; then
        printf 'FATAL: failed to build Chaste smoke program against %s\n' "${CHASTE_BUILD}"
        return 1
    fi

    local failures=0
    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"