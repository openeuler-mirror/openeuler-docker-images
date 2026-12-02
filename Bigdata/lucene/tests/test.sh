#!/bin/bash
# KunpengTest functional test for Apache Lucene.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG and DOCKER_IMAGE.
#
# The Dockerfile installs the official Lucene binary distribution into
# /usr/local/lucene (modules under modules/ and modules-thirdparty/) together
# with a JDK (java-21-openjdk-devel). Lucene is a library rather than a daemon,
# so this test exercises a real index write / search read-back path through the
# bundled modules and reads the release version from the lucene-core module
# descriptor shipped in the distribution.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

LUCENE_HOME="${LUCENE_HOME:-/usr/local/lucene}"
LUCENE_HOME="${LUCENE_HOME%/}"
LUCENE_MODULES="${LUCENE_HOME}/modules"
LUCENE_MODULES_THIRDPARTY="${LUCENE_HOME}/modules-thirdparty"
MODULE_PATH="${LUCENE_MODULES}:${LUCENE_MODULES_THIRDPARTY}"

JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk}"
JAVA_BIN="${JAVA_HOME%/}/bin/java"
JAVAC_BIN="${JAVA_HOME%/}/bin/javac"
if [ ! -x "${JAVA_BIN}" ]; then
    JAVA_BIN="$(command -v java 2>/dev/null || true)"
fi
if [ ! -x "${JAVAC_BIN}" ]; then
    JAVAC_BIN="$(command -v javac 2>/dev/null || true)"
fi

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_core_jar() {
    local f
    for f in "${LUCENE_MODULES}"/lucene-core-*.jar; do
        if [ -f "${f}" ]; then
            printf '%s\n' "${f}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local out ver
    if [ ! -d "${LUCENE_MODULES}" ]; then
        printf 'FAIL: lucene modules directory %s not found\n' "${LUCENE_MODULES}"
        return 1
    fi
    out="$("${JAVA_BIN}" --module-path "${MODULE_PATH}" \
        --describe-module org.apache.lucene.core 2>&1 || true)"
    # First line has the form:
    #   org.apache.lucene.core@10.6.0 file:///usr/local/lucene/modules/...
    ver="$(printf '%s\n' "${out}" \
        | sed -n 's/^org\.apache\.lucene\.core@\([^[:space:]]*\).*/\1/p' \
        | head -n 1)"
    if [ -z "${ver}" ]; then
        printf 'FAIL: could not read lucene-core module version: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: lucene-core module reports exact version %s\n' "${ver}"
        return 0
    fi
    printf 'FAIL: expected lucene-core version %s, got %s\n' \
        "${EXPECTED_VERSION}" "${ver}"
    return 1
}

test_index_search() {
    local core_jar out
    if [ -z "${JAVAC_BIN}" ] || [ ! -x "${JAVAC_BIN}" ]; then
        printf 'FAIL: javac not available in image\n'
        return 1
    fi
    if [ -z "${JAVA_BIN}" ] || [ ! -x "${JAVA_BIN}" ]; then
        printf 'FAIL: java not available in image\n'
        return 1
    fi
    core_jar="$(find_core_jar)" || {
        printf 'FAIL: lucene-core jar not found under %s\n' "${LUCENE_MODULES}"
        return 1
    }
    WORKDIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary work directory\n'
        return 1
    }
    mkdir -p "${WORKDIR}/classes"

    cat > "${WORKDIR}/LuceneCoreCheck.java" <<'JAVA_EOF'
import java.nio.file.Paths;
import org.apache.lucene.analysis.standard.StandardAnalyzer;
import org.apache.lucene.document.Document;
import org.apache.lucene.document.Field;
import org.apache.lucene.document.StringField;
import org.apache.lucene.document.TextField;
import org.apache.lucene.index.DirectoryReader;
import org.apache.lucene.index.IndexWriter;
import org.apache.lucene.index.IndexWriterConfig;
import org.apache.lucene.index.Term;
import org.apache.lucene.search.IndexSearcher;
import org.apache.lucene.search.ScoreDoc;
import org.apache.lucene.search.TermQuery;
import org.apache.lucene.search.TopDocs;
import org.apache.lucene.store.Directory;
import org.apache.lucene.store.FSDirectory;

public final class LuceneCoreCheck {
    private static Document makeDoc(String id, String content) {
        Document d = new Document();
        d.add(new StringField("id", id, Field.Store.YES));
        d.add(new TextField("content", content, Field.Store.YES));
        return d;
    }

    public static void main(String[] args) throws Exception {
        try (Directory dir = FSDirectory.open(Paths.get(args[0]));
             StandardAnalyzer analyzer = new StandardAnalyzer()) {
            IndexWriterConfig cfg = new IndexWriterConfig(analyzer);
            try (IndexWriter writer = new IndexWriter(dir, cfg)) {
                writer.addDocument(makeDoc("doc-1", "kunpengtest openeuler lucene"));
                writer.addDocument(makeDoc("doc-2", "unrelated document"));
                writer.commit();
            }
            try (DirectoryReader reader = DirectoryReader.open(dir)) {
                System.out.println("NUMDOCS=" + reader.numDocs());
                IndexSearcher searcher = new IndexSearcher(reader);
                TopDocs hits = searcher.search(
                    new TermQuery(new Term("content", "kunpengtest")), 10);
                System.out.println("HITS=" + hits.totalHits.value());
                if (hits.totalHits.value() == 1) {
                    ScoreDoc sd = hits.scoreDocs[0];
                    Document got = searcher.storedFields().document(sd.doc);
                    System.out.println("ID=" + got.get("id"));
                    System.out.println("CONTENT=" + got.get("content"));
                }
            }
        }
    }
}
JAVA_EOF

    if ! "${JAVAC_BIN}" -cp "${core_jar}" -d "${WORKDIR}/classes" \
        "${WORKDIR}/LuceneCoreCheck.java" > "${WORKDIR}/javac.log" 2>&1; then
        printf 'FAIL: compiling lucene index test failed: %s\n' \
            "$(tr '\n' ' ' < "${WORKDIR}/javac.log" | cut -c1-200)"
        return 1
    fi

    out="$("${JAVA_BIN}" -cp "${WORKDIR}/classes:${core_jar}" \
        LuceneCoreCheck "${WORKDIR}/index" 2>&1 || true)"

    if ! printf '%s\n' "${out}" | grep -qxF 'NUMDOCS=2'; then
        printf 'FAIL: expected 2 indexed documents, output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -qxF 'HITS=1'; then
        printf 'FAIL: expected exactly 1 search hit, output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -qxF 'ID=doc-1'; then
        printf 'FAIL: stored id not read back, output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -qxF 'CONTENT=kunpengtest openeuler lucene'; then
        printf 'FAIL: stored content not read back, output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    printf 'PASS: indexed documents and read matching stored fields back from disk\n'
    return 0
}

main() {
    local failures=0
    test_version       || failures=$((failures + 1))
    test_index_search  || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
