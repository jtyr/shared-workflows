# Helm functional tests

Run functional tests of a Helm chart in temporary K3d clusters by
[`helm-functest`](https://github.com/jtyr/helm-functest). The tests are in the
`tests/functest` directory of the chart. Charts without tests are skipped.

## Usage

```yaml
jobs:
  myJob:
    uses: jtyr/shared-workflows/.github/workflows/helm-functest.yaml@<sha> # <version>
    with:
      path: charts/mychart
```

## Inputs

| Name    | Default  | Description                                                                             |
| ------- | -------- | --------------------------------------------------------------------------------------- |
| `path`  | required | Directory with the Helm chart.                                                          |
| `suite` |          | Suite to run even if it's ignored. All suites which are not ignored are run by default. |
| `image` |          | Docker image used instead of the default `helm-functest` image.                         |

## Debugging

If a suite fails, the state of its cluster (Pods, events, logs, etc.) is printed
into the log of the job. Don't use any real secrets in the tests because the logs
of public repositories are visible to everybody.
