#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/detect-changes.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export ITEMS_PATH='charts' MARKER='Chart.yaml' VERSION_FILE='Chart.yaml'
    export BEFORE='' PR_HEAD='' BASE_REF='' RELATED='' ALL='false'
    export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t
    export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
    unset GITHUB_ACTIONS GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE

    cd "$BATS_TEST_TMPDIR" || return
    git init --quiet --initial-branch main repo
    cd repo || return
    chart foo 0.1.0
    chart bar 0.2.0
    commit
}

function chart() {
    mkdir --parents "charts/$1/templates"
    echo "version: $2" > "charts/$1/Chart.yaml"
    echo 'a: b' > "charts/$1/templates/a.yaml"
}

function commit() {
    git add --all
    git commit --quiet --message test
}

function paths() {
    get_output "$1" | jq --raw-output 'map(.path) | join(" ")'
}

@test 'fails without the MARKER variable' {
    MARKER='' run "$SCRIPT"

    [[ $status -eq 1 ]]
}

@test 'returns empty lists if no item has changed' {
    BEFORE=$(git rev-parse HEAD)
    echo test > README.md
    commit

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_output changed) == '[]' ]]
    [[ $(get_output released) == '[]' ]]
    [[ $(get_output hasChanged) == 'false' ]]
    [[ $(get_output hasReleased) == 'false' ]]
}

@test 'does not release a change without a version bump' {
    BEFORE=$(git rev-parse HEAD)
    echo 'a: c' > charts/foo/templates/a.yaml
    commit

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths changed) == 'charts/foo' ]]
    [[ $(get_output hasReleased) == 'false' ]]
}

@test 'covers all commits of the push' {
    BEFORE=$(git rev-parse HEAD)
    chart foo 0.1.1
    commit
    chart bar 0.3.0
    commit

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths released) == 'charts/bar charts/foo' ]]
    [[ $(get_output released | jq --compact-output '.[1]') == '{"name":"foo","path":"charts/foo","version":"0.1.1"}' ]]
}

@test 'reports deleted files but not deleted items' {
    BEFORE=$(git rev-parse HEAD)
    rm charts/foo/templates/a.yaml
    rm --recursive charts/bar
    commit

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths changed) == 'charts/foo' ]]
}

@test 'releases new items' {
    BEFORE=$(git rev-parse HEAD)
    chart baz 1.0.0
    commit

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths released) == 'charts/baz' ]]
}

@test 'releases everything in a new branch' {
    BEFORE='0000000000000000000000000000000000000000'

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths released) == 'charts/bar charts/foo' ]]
}

@test 'ignores changes merged into the base branch' {
    git checkout --quiet -b feature
    chart foo 0.1.1
    commit
    PR_HEAD=$(git rev-parse HEAD)
    git checkout --quiet main
    chart bar 0.3.0
    commit
    git update-ref refs/remotes/origin/main main
    BASE_REF='main'

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths changed) == 'charts/foo' ]]
    [[ $(paths released) == 'charts/foo' ]]
}

@test 'lists everything as changed when started manually' {
    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths changed) == 'charts/bar charts/foo' ]]
    [[ $(get_output hasReleased) == 'false' ]]
}

@test 'lists everything as changed with the ALL variable' {
    BEFORE=$(git rev-parse HEAD)
    chart foo 0.1.1
    commit

    ALL='true' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths changed) == 'charts/bar charts/foo' ]]
    [[ $(paths released) == 'charts/foo' ]]
}

@test 'adds related items without releasing them' {
    mkdir --parents helper-charts/foo-test
    echo 'version: 0.1.0' > helper-charts/foo-test/Chart.yaml
    commit
    BEFORE=$(git rev-parse HEAD)
    chart foo 0.1.1
    commit

    RELATED='foo: helper-charts/foo-test' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths changed) == 'charts/foo helper-charts/foo-test' ]]
    [[ $(paths released) == 'charts/foo' ]]
}

@test 'adds a related item when only the item itself changes' {
    mkdir --parents helper-charts/foo-test
    echo 'version: 0.1.0' > helper-charts/foo-test/Chart.yaml
    commit
    BEFORE=$(git rev-parse HEAD)
    echo 'version: 0.2.0' > helper-charts/foo-test/Chart.yaml
    commit

    RELATED='foo: helper-charts/foo-test' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(paths changed) == 'helper-charts/foo-test' ]]
    [[ $(get_output released) == '[]' ]]
}

@test 'supports images in the root of the repository' {
    BEFORE=$(git rev-parse HEAD)
    mkdir my-image docs
    echo 'FROM scratch' > my-image/Dockerfile
    echo '1.2.3' > my-image/.version
    echo test > docs/README.md
    commit

    ITEMS_PATH='.' MARKER='Dockerfile' VERSION_FILE='.version' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_output released) == '[{"name":"my-image","path":"my-image","version":"1.2.3"}]' ]]
}

@test 'fails if the version is missing' {
    BEFORE=$(git rev-parse HEAD)
    echo 'name: foo' > charts/foo/Chart.yaml
    commit

    run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'No version found in charts/foo/Chart.yaml'* ]]
}

@test 'fails if the previous commit is not available' {
    BEFORE='1111111111111111111111111111111111111111' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'full history'* ]]
}
