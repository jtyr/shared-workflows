# Publish chart

Push a Helm chart package into an OCI registry. Fails if the version already
exists. Requires Helm logged in to the registry.

## Usage

```yaml
steps:
  - uses: jtyr/shared-workflows/.github/actions/setup-tools@<sha> # <version>
    with:
      installHelm: true

  - uses: docker/login-action@<sha> # <version>
    with:
      registry: ghcr.io
      username: ${{ github.actor }}
      password: ${{ github.token }}

  - id: publish
    uses: jtyr/shared-workflows/.github/actions/publish-chart@<sha> # <version>
    with:
      directory: ${{ runner.temp }}/package
      repository: ghcr.io/my-org/helm/my-repo
```

## Inputs

| Name         | Default  | Description                                                                                                                                                |
| ------------ | -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `directory`  | required | Directory with a single Helm chart package.                                                                                                                |
| `repository` | required | Registry and repository without the chart name (e.g. `ghcr.io/jtyr/helm/helm-charts`). The chart name is not added if the repository already ends with it. |

## Outputs

| Name      | Description                                           |
| --------- | ----------------------------------------------------- |
| `name`    | Full name of the published chart without the version. |
| `version` | Version of the published chart.                       |
| `digest`  | Digest of the published chart.                        |
