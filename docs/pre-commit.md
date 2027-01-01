# Pre-commit

Install the selected tools and run [`pre-commit`](https://pre-commit.com/) for
the files changed by the pull request. Use it only in workflows triggered by
`pull_request`.

## Usage

```yaml
jobs:
  myJob:
    uses: jtyr/shared-workflows/.github/workflows/pre-commit.yaml@<sha> # <version>
    with:
      installHelm: true
```

## Inputs

| Name                 | Default | Description                                      |
| -------------------- | ------- | ------------------------------------------------ |
| `installBats`        | `false` | Whether to install Bats.                         |
| `installGo`          | `false` | Whether to install Go.                           |
| `installHelm`        | `false` | Whether to install Helm and its unittest plugin. |
| `installHelmDocs`    | `false` | Whether to install helm-docs.                    |
| `installKubeconform` | `false` | Whether to install Kubeconform.                  |
| `installShellcheck`  | `false` | Whether to install ShellCheck.                   |
