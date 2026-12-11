# Operations notes

This repository treats token usage logs as monthly text files named
`usage-YYYY-MM.log`. The rotator compresses files at or before the cutoff
month and leaves later files untouched.

## Ordering and retention

Archives are sorted lexicographically by filename. Because the month suffix
uses zero-padded `YYYY-MM`, this ordering matches chronological order. The
retention count applies after rotation, so a single run can archive old logs
and prune excess archives. If an archive already exists, the source log is
kept and counted as skipped rather than overwritten.

## Failure handling

The command exits with status 2 when the config file is missing, a scalar is
invalid, or the log directory does not exist. A missing archive directory is
created during a normal run. Existing archives are never overwritten; the
source log remains available for manual inspection.

## Dry runs

`--dry-run` performs the same scan and prints planned rotations and prunes
without creating directories, writing archives, or removing sources.
