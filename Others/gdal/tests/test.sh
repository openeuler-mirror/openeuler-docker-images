#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output version

    if ! output="$(gdalinfo --version 2>&1)"; then
        fail "gdalinfo --version exited non-zero: ${output}"
        return 1
    fi

    if [[ ! "${output}" =~ ^GDAL[[:space:]]+([^,[:space:]]+) ]]; then
        fail "unable to parse gdalinfo --version output: ${output}"
        return 1
    fi
    version="${BASH_REMATCH[1]}"

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected GDAL ${EXPECTED_VERSION}, actual=<${output}>"
        return 1
    fi

    printf 'PASS: gdalinfo reports exact version %s\n' "${version}"
}

test_raster_create_readback() {
    local raster output

    raster="${WORKDIR}/sample.tif"

    if ! gdal_create -outsize 16 16 -bands 1 -burn 42 \
            -a_srs EPSG:4326 "${raster}" >/dev/null 2>&1; then
        fail "gdal_create failed for ${raster}"
        return 1
    fi

    if ! output="$(python3 -c '
import sys
from osgeo import gdal

ds = gdal.Open(sys.argv[1], gdal.GA_ReadOnly)
if ds is None:
    raise SystemExit("gdal.Open returned None")
size = (ds.RasterXSize, ds.RasterYSize)
if size != (16, 16) or ds.RasterCount != 1:
    raise SystemExit("unexpected size/band count: %r/%r" % (size, ds.RasterCount))
arr = ds.GetRasterBand(1).ReadAsArray()
if arr.shape != (16, 16):
    raise SystemExit("unexpected array shape: %r" % (arr.shape,))
if not (arr == 42).all():
    raise SystemExit("unexpected pixel values: min=%r max=%r" % (arr.min(), arr.max()))
' "${raster}" 2>&1)"; then
        fail "Python osgeo raster read-back failed: ${output}"
        return 1
    fi

    printf 'PASS: GTiff create and read-back through Python bindings (16x16, value 42)\n'
}

test_vector_create_and_query() {
    local geojson gpkg output

    geojson="${WORKDIR}/point.geojson"
    gpkg="${WORKDIR}/point.gpkg"

    cat > "${geojson}" <<'EOF'
{"type":"FeatureCollection","features":[{"type":"Feature","properties":{"name":"gdal"},"geometry":{"type":"Point","coordinates":[8.54,47.37]}}]}
EOF

    if ! ogr2ogr -f GPKG "${gpkg}" "${geojson}" >/dev/null 2>&1; then
        fail "ogr2ogr GeoJSON to GeoPackage conversion failed"
        return 1
    fi

    if ! output="$(python3 -c '
import sys
from osgeo import ogr

ds = ogr.Open(sys.argv[1])
if ds is None:
    raise SystemExit("ogr.Open returned None")
layer = ds.GetLayer(0)
if layer is None:
    raise SystemExit("no layer in converted GeoPackage")
count = layer.GetFeatureCount()
if count != 1:
    raise SystemExit("unexpected feature count: %r" % (count,))
feat = layer.GetNextFeature()
if feat is None:
    raise SystemExit("no feature returned")
name = feat.GetField("name")
if name != "gdal":
    raise SystemExit("attribute not preserved: name=%r" % (name,))
geom = feat.GetGeometryRef()
if geom is None:
    raise SystemExit("geometry not preserved: None")
if geom.GetGeometryName() != "POINT":
    raise SystemExit("geometry type not preserved: %r" % (geom.GetGeometryName(),))
wkt = geom.ExportToWkt()
if not wkt.startswith("POINT ("):
    raise SystemExit("unexpected geometry WKT: %r" % (wkt,))
coords = wkt[wkt.index("(") + 1:wkt.index(")")].split()
x, y = float(coords[0]), float(coords[1])
if abs(x - 8.54) > 1e-6 or abs(y - 47.37) > 1e-6:
    raise SystemExit("coordinates not preserved: %r,%r" % (x, y))
' "${gpkg}" 2>&1)"; then
        fail "Python osgeo.ogr vector read-back failed: ${output}"
        return 1
    fi

    printf 'PASS: GeoJSON to GeoPackage conversion preserves 1 feature, name attribute and POINT coordinates\n'
}

test_srs_transform() {
    local output x y

    if ! output="$(printf '0 0\n' | gdaltransform -s_srs EPSG:4326 -t_srs EPSG:3857 2>&1)"; then
        fail "gdaltransform exited non-zero: ${output}"
        return 1
    fi

    if ! read -r x y _ <<< "${output}"; then
        fail "unable to parse gdaltransform output: ${output}"
        return 1
    fi

    if ! python3 -c 'import sys; x = float(sys.argv[1]); y = float(sys.argv[2]); assert abs(x) < 1e-6 and abs(y) < 1e-6' "${x}" "${y}" 2>/dev/null; then
        fail "unexpected coordinate transform output: ${output}"
        return 1
    fi

    printf 'PASS: EPSG:4326 to EPSG:3857 transform through PROJ\n'
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/gdal-tests.XXXXXX")"
    if [[ ! -d "${WORKDIR}" ]]; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_raster_create_readback; then
        failures=$((failures + 1))
    fi
    if ! test_vector_create_and_query; then
        failures=$((failures + 1))
    fi
    if ! test_srs_transform; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
