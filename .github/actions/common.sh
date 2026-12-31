# shellcheck shell=bash

# Print an error message and exit.
function fail() {
    msg error "$1"
    exit 1
}

# Print a message to STDERR, as a workflow annotation when running in GitHub.
function msg() {
    local level=$1
    local text=$2

    if [[ -n ${GITHUB_ACTIONS:-} ]]; then
        echo "::$level::$text" >&2
    else
        echo "${level^^}: $text" >&2
    fi
}

# Exit if any of the listed environment variables is empty.
function require_env() {
    local name

    for name in "$@"; do
        if [[ -z ${!name:-} ]]; then
            fail "Variable $name is not defined."
        fi
    done
}

# Print the full name of the package. The name is not repeated if the repository
# already ends with it. OCI repository names must be lowercase.
function package_name() {
    local repository=${1,,}
    local name=$2

    if [[ ${repository##*/} == "$name" ]]; then
        echo "$repository"
    else
        echo "$repository/$name"
    fi
}

# Write an output of the GitHub Action.
function set_output() {
    echo "$1=$2" >> "${GITHUB_OUTPUT:-/dev/stdout}"
}
