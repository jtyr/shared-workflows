#!/usr/bin/env bats

# Check that the documentation lists the same inputs and outputs as the
# definition of the workflow or action.

function setup() {
    cd "$BATS_TEST_DIRNAME/../.." || return 1
}

# Print the name and the default value of all inputs and the names of all
# outputs as they should be documented.
function defined() {
    local file=$1
    local prefix=$2

    yq --output-format json "$prefix // {}" "$file" | jq --raw-output '
        ((.inputs // {}) | to_entries[] |
            (.value.default // "" | tostring) as $default |
            (if .value.required then "required"
             elif .value.default == false then "`false`"
             elif $default == "" then ""
             else "`\($default)`" end) as $documented |
            "input `\(.key)` \($documented)"),
        ((.outputs // {}) | keys[] | "output `\(.)` ")'  | sort
}

# Print the same from the tables in the documentation.
function documented() {
    awk -F ' *[|] *' '
        /^## / { section = $0 }
        section == "## Inputs" && $2 ~ /^`/ { print "input " $2 " " $3 }
        section == "## Outputs" && $2 ~ /^`/ { print "output " $2 " " }
    ' "$1" | sort
}

function check() {
    [[ -f $2 ]] || {
        echo "Missing $2"
        return 1
    }

    diff --label "$1" --label "$2" --unified=0 \
        <(defined "$1" "$3") <(documented "$2")
}

@test 'all workflows are documented' {
    local file name
    local failed=0

    for file in .github/workflows/*.yaml; do
        name=$(basename "$file" .yaml)

        if [[ $(yq '.on | has("workflow_call")' "$file") == 'true' ]]; then
            check "$file" "docs/$name.md" '.on.workflow_call' || failed=1
            grep --quiet --fixed-strings "(docs/$name.md)" README.md || failed=1
        fi
    done

    [[ $failed -eq 0 ]]
}

@test 'all actions are documented' {
    local file dir
    local failed=0

    for file in .github/actions/*/action.yaml; do
        dir=$(dirname "$file")
        check "$file" "$dir/README.md" '.' || failed=1
        grep --quiet --fixed-strings "($dir/README.md)" README.md || failed=1
    done

    [[ $failed -eq 0 ]]
}
