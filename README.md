# usage-rotate

`usage-rotate` archives monthly token usage logs as gzip files and removes
archives beyond a configured retention count. The entry point is
`bin/usage-rotate`; it reads a small YAML file and uses only POSIX shell
utilities plus `gzip` and `date`.

## Quick start

Run from a directory containing `logs/`:

```sh
bin/usage-rotate --config config/usage-rotate.yml
```

The default cutoff is the previous calendar month. To process a specific
month or preview the result:

```sh
bin/usage-rotate --month 2024-01 --dry-run
```

## Options

| Flag | Value | Meaning |
| --- | --- | --- |
| `--config` | path | YAML configuration file |
| `--month` | `YYYY-MM` | Rotate logs up to and including this month |
| `--log-dir` | path | Override `log_dir` from the config |
| `--archive-dir` | path | Override `archive_dir` from the config |
| `--dry-run` | none | Print planned actions without writing files |
| `--help` | none | Show usage text |

## Configuration

The YAML file accepts scalar keys. Relative paths are resolved from the
current working directory.

```yaml
log_dir: ./logs
archive_dir: ./archive
file_pattern: usage-*.log
retention_count: 12
dry_run: false
```

`retention_count` is the number of newest gzip archives to keep. A value of
zero disables pruning. `dry_run` can be overridden by the flag.

## Input and output

Log files must be named `usage-YYYY-MM.log`. Given:

```text
logs/usage-2024-01.log
logs/usage-2024-02.log
```

a January cutoff produces:

```text
archive/usage-2024-01.log.gz
rotated=1 skipped=0 cutoff=2024-01
```

Existing archives are not overwritten; the source file is left in place and
reported as skipped. Unrecognised filenames are also skipped.

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Run completed, including dry runs |
| `2` | Invalid flag, config value, or missing log directory |

## Tests

```sh
tests/run-tests.sh
```

The test harness uses temporary directories and checks config parsing,
month validation, dry-run behaviour, compression, and archive pruning.
