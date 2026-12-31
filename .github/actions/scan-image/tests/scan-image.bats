#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/scan-image.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export GITHUB_STEP_SUMMARY="$BATS_TEST_TMPDIR/summary"
    export TRIVY_LOG="$BATS_TEST_TMPDIR/trivy"
    export ARCHIVE="$BATS_TEST_TMPDIR/foo.tar"
    export SEVERITY='CRITICAL'
    export FINDINGS='[{"VulnerabilityID": "CVE-1", "PkgName": "bar", "InstalledVersion": "1", "Severity": "CRITICAL"}]'
    unset GITHUB_ACTIONS IGNORE_UNFIXED FAIL_ON_VULNERABILITIES
    setup_mocks

    mkdir "$BATS_TEST_TMPDIR/archives"
    create_archive "$BATS_TEST_TMPDIR/archives/amd64.tar" amd64 attestation
    create_archive "$BATS_TEST_TMPDIR/archives/arm64.tar" arm64 attestation
    GITHUB_OUTPUT=/dev/null DIRECTORY="$BATS_TEST_TMPDIR/archives" DESTINATION="$ARCHIVE" \
        IMAGE_NAME='foo' IMAGE_VERSION='0.1.0' \
        "$BATS_TEST_DIRNAME/../../assemble-image/scripts/assemble-image.sh"
}

@test 'scans each platform once and skips attestations' {
    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(wc --lines < "$TRIVY_LOG") -eq 2 ]]
    [[ $(< "$TRIVY_LOG") != *'--ignore-unfixed'* ]]
    [[ $(get_output count) -eq 2 ]]
}

@test 'reports the findings in the summary' {
    run "$SCRIPT"

    [[ $status -eq 0 ]]
    grep --quiet 'foo (linux/amd64)' "$GITHUB_STEP_SUMMARY"
    grep --quiet 'foo (linux/arm64)' "$GITHUB_STEP_SUMMARY"
    [[ $(grep --count 'CVE-1' "$GITHUB_STEP_SUMMARY") -eq 2 ]]
}

@test 'reports no findings' {
    FINDINGS='null' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_output count) -eq 0 ]]
    grep --quiet 'No vulnerabilities found' "$GITHUB_STEP_SUMMARY"
}

@test 'ignores unfixed vulnerabilities if requested' {
    IGNORE_UNFIXED='true' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(grep --count -e '--ignore-unfixed' "$TRIVY_LOG") -eq 2 ]]
}

@test 'fails on vulnerabilities only if requested' {
    FAIL_ON_VULNERABILITIES='true' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'Found 2 vulnerabilities'* ]]
    grep --quiet 'CVE-1' "$GITHUB_STEP_SUMMARY"

    FINDINGS='[]' FAIL_ON_VULNERABILITIES='true' run "$SCRIPT"

    [[ $status -eq 0 ]]
}

@test 'fails if Trivy fails' {
    TRIVY_ERROR='no database' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'no database'* ]]
}
