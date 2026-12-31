#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

# Set the commits to compare. The base is empty if there is nothing to compare
# with (e.g. when the workflow was started manually).
function resolve_commits() {
    head='HEAD'
    base=''

    if [[ -n ${PR_HEAD:-} ]]; then
        # Compare with the point where the branch started so changes merged into
        # the base branch in the meantime are not included
        head=$PR_HEAD
        base=$(git merge-base "origin/$BASE_REF" "$PR_HEAD")
    elif [[ ${BEFORE:-} =~ ^0+$ ]]; then
        # New branch, compare with an empty tree
        base=$(git hash-object -t tree /dev/null)
    elif [[ -n ${BEFORE:-} ]]; then
        if ! git cat-file -e "$BEFORE^{commit}" 2> /dev/null; then
            fail "Commit $BEFORE not found. Is the full history checked out?"
        fi

        base=$BEFORE
    fi
}

# Print the version of the item in the commit or nothing if there is none.
function read_version() {
    local commit=$1
    local file="$2/$VERSION_FILE"
    local content

    content=$(git show "$commit:$file" 2> /dev/null) || return 0

    if [[ $file == *.yaml || $file == *.yml ]]; then
        yq '.version // ""' <<< "$content"
    else
        tr --delete '[:space:]' <<< "$content"
    fi
}

# Check whether anything in the directory has changed.
function is_changed() {
    [[ -n $base ]] && ! git diff --quiet "$base" "$head" -- "$1"
}

# Print the item as JSON.
function item_json() {
    jq --null-input --compact-output \
        --arg name "$(basename "$1")" \
        --arg path "$1" \
        --arg version "$2" \
        '{name: $name, path: $path, version: $version}'
}

# Print names of all directories in the items path.
function list_dirs() {
    local tree=$head

    if [[ $ITEMS_PATH != '.' ]]; then
        tree="$head:$ITEMS_PATH"
    fi

    git ls-tree -d --name-only "$tree"
}

# Print the lines read from STDIN as a JSON list without duplicates.
function to_list() {
    jq --slurp --compact-output 'unique_by(.path)'
}

function main() {
    local name dir version previous dirs
    local changed=''
    local released=''
    local names=' '
    local all=${ALL:-false}

    require_env ITEMS_PATH MARKER VERSION_FILE
    ITEMS_PATH=${ITEMS_PATH%/}

    resolve_commits

    if [[ -z $base ]]; then
        msg notice 'Nothing to compare with, listing all items as changed.'
        all='true'
    fi

    dirs=$(list_dirs) || fail "Directory $ITEMS_PATH not found."

    while read -r name; do
        dir="$ITEMS_PATH/$name"
        dir=${dir#./}

        if [[ -z $name ]] || ! git cat-file -e "$head:$dir/$MARKER" 2> /dev/null; then
            continue
        fi

        version=$(read_version "$head" "$dir")

        if [[ -z $version ]]; then
            fail "No version found in $dir/$VERSION_FILE."
        fi

        if [[ $all == 'true' ]] || is_changed "$dir"; then
            changed+="$(item_json "$dir" "$version")"$'\n'
            names+="$name "
        fi

        if is_changed "$dir"; then
            previous=$(read_version "$base" "$dir")

            if [[ $version != "$previous" ]]; then
                released+="$(item_json "$dir" "$version")"$'\n'
            fi
        fi
    done <<< "$dirs"

    while IFS=': ' read -r name dir; do
        if [[ -z $name ]]; then
            continue
        elif ! git cat-file -e "$head:$dir/$MARKER" 2> /dev/null; then
            fail "Related item $dir not found."
        fi

        if [[ $all == 'true' || $names == *" $name "* ]] || is_changed "$dir"; then
            changed+="$(item_json "$dir" "$(read_version "$head" "$dir")")"$'\n'
        fi
    done <<< "${RELATED:-}"

    changed=$(to_list <<< "$changed")
    released=$(to_list <<< "$released")

    msg notice "Changed: $(jq --raw-output 'map(.path) | join(", ")' <<< "$changed")"
    msg notice "Released: $(jq --raw-output 'map(.path) | join(", ")' <<< "$released")"

    set_output changed "$changed"
    set_output released "$released"
    set_output hasChanged "$(jq 'length > 0' <<< "$changed")"
    set_output hasReleased "$(jq 'length > 0' <<< "$released")"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
