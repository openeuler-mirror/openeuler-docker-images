#!/bin/bash
set -uo pipefail

EXPECTED_VERSION="${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local actual
    actual=$(python3 -c "import importlib.metadata; print(importlib.metadata.version('langchain'))" 2>/dev/null)
    if [ "$actual" = "$EXPECTED_VERSION" ]; then
        echo "PASS: langchain version is $actual"
        return 0
    fi
    echo "FAIL: expected langchain version $EXPECTED_VERSION, got ${actual:-<empty>}"
    return 1
}

test_import() {
    if python3 -c "import langchain" >/dev/null 2>&1; then
        echo "PASS: langchain imports successfully"
        return 0
    fi
    echo "FAIL: langchain failed to import"
    return 1
}

test_prompt_template() {
    local out
    out=$(python3 -c "from langchain_core.prompts import PromptTemplate; print(PromptTemplate.from_template('Hello {name}').format(name='world'))" 2>/dev/null)
    if [ "$out" = "Hello world" ]; then
        echo "PASS: PromptTemplate formats correctly"
        return 0
    fi
    echo "FAIL: PromptTemplate output was '${out}'"
    return 1
}

test_runnable_chain() {
    local out
    out=$(python3 -c "from langchain_core.runnables import RunnableLambda; print(RunnableLambda(lambda x: x * 2).invoke(21))" 2>/dev/null)
    if [ "$out" = "42" ]; then
        echo "PASS: Runnable chain invocation returns expected result"
        return 0
    fi
    echo "FAIL: Runnable chain output was '${out}'"
    return 1
}

main() {
    local failed=0
    test_version || failed=1
    test_import || failed=1
    test_prompt_template || failed=1
    test_runnable_chain || failed=1
    return "$failed"
}

main "$@"
