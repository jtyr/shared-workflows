# Scan image

Scan all platforms of an OCI archive for vulnerabilities by Trivy and add the
findings to the job summary. Requires Trivy.

## Usage

```yaml
steps:
  - uses: jtyr/shared-workflows/.github/actions/setup-tools@<sha> # <version>
    with:
      installTrivy: true

  - id: scan
    uses: jtyr/shared-workflows/.github/actions/scan-image@<sha> # <version>
    with:
      archive: ${{ runner.temp }}/image.tar
      severity: HIGH,CRITICAL
```

## Inputs

| Name                    | Default    | Description                                      |
| ----------------------- | ---------- | ------------------------------------------------ |
| `archive`               | required   | Path to the OCI archive.                         |
| `severity`              | `CRITICAL` | Severities to report, separated by a comma.      |
| `ignoreUnfixed`         | `false`    | Whether to ignore vulnerabilities without a fix. |
| `failOnVulnerabilities` | `false`    | Whether to fail if any vulnerability is found.   |

## Outputs

| Name    | Description                          |
| ------- | ------------------------------------ |
| `count` | Number of the vulnerabilities found. |
