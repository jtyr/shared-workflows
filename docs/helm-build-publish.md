# Helm build and publish

Lint, package, publish and sign a Helm chart. It combines the
[`helm-build`](helm-build.md) and [`helm-publish`](helm-publish.md) workflows.

## Usage

```yaml
jobs:
  myJob:
    permissions:
      attestations: write
      contents: read
      id-token: write
      packages: write
    uses: jtyr/shared-workflows/.github/workflows/helm-build-publish.yaml@<sha> # <version>
    with:
      path: charts/mychart
```

## Inputs

| Name         | Default   | Description                                                                                                                                                         |
| ------------ | --------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `path`       | required  | Directory with the Helm chart.                                                                                                                                      |
| `registry`   | `ghcr.io` | Registry where the chart is published.                                                                                                                              |
| `repository` |           | Repository in the registry without the chart name, `<owner>/helm/<repository name>` by default. The chart name is not added if the repository already ends with it. |
| `sign`       | `true`    | Whether to sign the chart by Cosign. The signature is recorded in a public log, including the name of the GitHub repository.                                        |
| `provenance` | `true`    | Whether to attest how the chart was built.                                                                                                                          |

## Outputs

| Name      | Description                                           |
| --------- | ----------------------------------------------------- |
| `name`    | Full name of the published chart without the version. |
| `version` | Version of the published chart.                       |
| `digest`  | Digest of the published chart.                        |

## Release of changed charts

This releases all charts whose version has changed:

```yaml
name: Release

on:
  push:
    branches:
      - main

permissions:
  contents: read

jobs:
  detectChanges:
    runs-on: ubuntu-latest
    outputs:
      charts: ${{ steps.detect.outputs.released }}
      hasCharts: ${{ steps.detect.outputs.hasReleased }}
    steps:
      - uses: actions/checkout@<sha> # <version>
        with:
          fetch-depth: 0

      - id: detect
        uses: jtyr/shared-workflows/.github/actions/detect-changes@<sha> # <version>
        with:
          path: charts
          marker: Chart.yaml
          versionFile: Chart.yaml

  publish:
    needs: detectChanges
    if: needs.detectChanges.outputs.hasCharts == 'true'
    permissions:
      attestations: write
      contents: read
      id-token: write
      packages: write
    strategy:
      fail-fast: false
      matrix:
        chart: ${{ fromJSON(needs.detectChanges.outputs.charts) }}
    uses: jtyr/shared-workflows/.github/workflows/helm-build-publish.yaml@<sha> # <version>
    with:
      path: ${{ matrix.chart.path }}
```

## Name of the package

The chart is published as `ghcr.io/<owner>/helm/<repository>/<chart>`. The last
part is left out if the chart has the same name as the repository.

## Private repositories

Set `sign` and `provenance` to `false` in private repositories. The signature is
recorded in a public log including the name of the repository, and the
attestations require GitHub Enterprise Cloud.
