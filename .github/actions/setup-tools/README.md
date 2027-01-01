# Setup tools

Install tools needed by the workflows and the pre-commit hooks.

## Usage

```yaml
steps:
  - uses: jtyr/shared-workflows/.github/actions/setup-tools@<sha> # <version>
    with:
      installHelm: true
      installShellcheck: true
```

## Inputs

| Name                 | Default | Description                                      |
| -------------------- | ------- | ------------------------------------------------ |
| `installBats`        | `false` | Whether to install Bats.                         |
| `installCrane`       | `false` | Whether to install Crane.                        |
| `installGo`          | `false` | Whether to install Go.                           |
| `installHelm`        | `false` | Whether to install Helm and its unittest plugin. |
| `installHelmDocs`    | `false` | Whether to install helm-docs.                    |
| `installKubeconform` | `false` | Whether to install Kubeconform.                  |
| `installPreCommit`   | `false` | Whether to install pre-commit. It needs Python.  |
| `installShellcheck`  | `false` | Whether to install ShellCheck.                   |
| `installTrivy`       | `false` | Whether to install Trivy.                        |
