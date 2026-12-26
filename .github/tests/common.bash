# shellcheck shell=bash

# Create a directory for mocked commands and prepend it to PATH.
function setup_mocks() {
    MOCKS_DIR="$BATS_TEST_TMPDIR/mocks"
    mkdir --parents "$MOCKS_DIR"
    PATH="$MOCKS_DIR:$PATH"
}

# Create a mocked command from the script body on STDIN.
function mock() {
    { echo '#!/usr/bin/env bash'; cat; } > "$MOCKS_DIR/$1"
    chmod +x "$MOCKS_DIR/$1"
}

# Print an output written by the tested script.
function get_output() {
    sed --quiet "s/^$1=//p" "$GITHUB_OUTPUT"
}
