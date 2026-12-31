# Shared workflows

Reusable GitHub workflows and actions.

## Usage

Pin the workflows and actions to the commit SHA of a release. The workflows use
their own actions from the same commit.

```yaml
jobs:
  preCommit:
    uses: jtyr/shared-workflows/.github/workflows/pre-commit.yaml@<sha> # <version>
    with:
      installHelm: true
```

All inputs and outputs are described in the individual workflow and action
files.

## Workflows

| Workflow                  | Description                                       |
| ------------------------- | ------------------------------------------------- |
| `pre-commit.yaml`         | Install the selected tools and run `pre-commit`.  |
| `helm-build.yaml`         | Lint and package a chart, save it as an artifact. |
| `helm-publish.yaml`       | Publish and sign a chart from an artifact.        |
| `helm-build-publish.yaml` | Build and publish a chart.                        |

Charts are published as `ghcr.io/<owner>/helm/<repository>/<chart>`. Publishing
fails if the version already exists.

### Release charts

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

### Private repositories

Set `sign` and `provenance` to `false` in private repositories. The signature
is recorded in a public log including the name of the repository, and the
attestations require GitHub Enterprise Cloud.

## Actions

| Action           | Description                                        |
| ---------------- | -------------------------------------------------- |
| `detect-changes` | Detect which charts or images have changed.        |
| `package-chart`  | Lint and package a chart.                          |
| `publish-chart`  | Push a chart into an OCI registry.                 |
| `setup-tools`    | Install tools (Bats, Go, Helm, Kubeconform, etc.). |

### Change detection

The `detect-changes` action works with any directories that contain a marker
file:

| Input         | Charts       | Images       |
| ------------- | ------------ | ------------ |
| `path`        | `charts`     | `.`          |
| `marker`      | `Chart.yaml` | `Dockerfile` |
| `versionFile` | `Chart.yaml` | `.version`   |

It provides the lists `changed` (any file has changed) and `released` (the
version has changed) in the following format:

```json
[
  {
    "name": "example",
    "path": "charts/example",
    "version": "0.1.0"
  }
]
```

## Author

Jiri Tyr
