#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

function main() {
    local name version

    require_env CHART_PATH DESTINATION

    if [[ ! -f $CHART_PATH/Chart.yaml ]]; then
        fail "No Chart.yaml found in $CHART_PATH."
    fi

    name=$(yq '.name' "$CHART_PATH/Chart.yaml")
    version=$(yq '.version' "$CHART_PATH/Chart.yaml")

    if [[ $name != "$(basename "$(realpath "$CHART_PATH")")" ]]; then
        fail "Chart name $name doesn't match its directory $CHART_PATH."
    fi

    if [[ -f $CHART_PATH/Chart.lock ]]; then
        helm dependency build "$CHART_PATH"
    elif [[ $(yq '.dependencies // [] | length' "$CHART_PATH/Chart.yaml") -gt 0 ]]; then
        helm dependency update "$CHART_PATH"
    fi

    helm lint "$CHART_PATH"
    helm package "$CHART_PATH" --destination "$DESTINATION"

    set_output name "$name"
    set_output version "$version"
    set_output package "$DESTINATION/$name-$version.tgz"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
