# shellcheck shell=bash

# Use the shared mocked commands instead of the real ones.
function setup_mocks() {
    PATH="$(dirname "${BASH_SOURCE[0]}")/mocks:$PATH"
}

# Print an output written by the tested script.
function get_output() {
    sed --quiet "s/^$1=//p" "$GITHUB_OUTPUT"
}
