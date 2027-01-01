# Helm build

Lint and package a Helm chart and save it as an artifact. The chart is not
published.

## Usage

```yaml
jobs:
  myJob:
    uses: jtyr/shared-workflows/.github/workflows/helm-build.yaml@<sha> # <version>
    with:
      path: charts/mychart
```

## Inputs

| Name           | Default  | Description                                           |
| -------------- | -------- | ----------------------------------------------------- |
| `path`         | required | Directory with the Helm chart.                        |
| `artifactName` |          | Name of the artifact, `helm-<chart name>` by default. |

## Outputs

| Name           | Description                                  |
| -------------- | -------------------------------------------- |
| `artifactName` | Name of the artifact with the chart package. |
| `name`         | Name of the chart.                           |
| `version`      | Version of the chart.                        |
