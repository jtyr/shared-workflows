#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/package-chart.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export HELM_LOG="$BATS_TEST_TMPDIR/helm"
    export CHART_PATH="$BATS_TEST_TMPDIR/foo"
    export DESTINATION="$BATS_TEST_TMPDIR/package"
    unset GITHUB_ACTIONS
    setup_mocks
    mock helm <<'MOCK'
echo "$1 $2" >> "$HELM_LOG"
MOCK

    mkdir "$CHART_PATH"
    printf 'name: foo\nversion: 0.1.0\n' > "$CHART_PATH/Chart.yaml"
}

@test 'fails without a chart' {
    CHART_PATH="$BATS_TEST_TMPDIR/bar" run "$SCRIPT"

    [[ $status -eq 1 ]]
}

@test 'fails if the name does not match the directory' {
    printf 'name: bar\nversion: 0.1.0\n' > "$CHART_PATH/Chart.yaml"

    run "$SCRIPT"

    [[ $status -eq 1 ]]
}

@test 'packages the chart' {
    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_output package) == "$DESTINATION/foo-0.1.0.tgz" ]]
    run ! grep dependency "$HELM_LOG"
}

@test 'updates dependencies without a lock file' {
    printf 'dependencies:\n  - name: bar\n' >> "$CHART_PATH/Chart.yaml"

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    grep 'dependency update' "$HELM_LOG"
}

@test 'uses the lock file of dependencies' {
    printf 'dependencies:\n  - name: bar\n' >> "$CHART_PATH/Chart.yaml"
    touch "$CHART_PATH/Chart.lock"

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    grep 'dependency build' "$HELM_LOG"
}
