# Package chart

Lint and package a Helm chart. Requires Helm.

## Usage

```yaml
steps:
  - uses: jtyr/shared-workflows/.github/actions/setup-tools@<sha> # <version>
    with:
      installHelm: true

  - id: package
    uses: jtyr/shared-workflows/.github/actions/package-chart@<sha> # <version>
    with:
      path: charts/mychart
      destination: ${{ runner.temp }}/package
```

## Inputs

| Name          | Default  | Description                             |
| ------------- | -------- | --------------------------------------- |
| `path`        | required | Directory with the Helm chart.          |
| `destination` | required | Directory where the package is created. |

## Outputs

| Name      | Description                  |
| --------- | ---------------------------- |
| `name`    | Name of the chart.           |
| `version` | Version of the chart.        |
| `package` | Path to the created package. |
