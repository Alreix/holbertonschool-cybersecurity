# Shell Operations

Eight independent Bash exercises for common Linux operations: redirecting output, checking account data, renaming and filtering files, masking IP addresses, managing accounts, checking a network service, and archiving logs. Each numbered script performs one task; the matching `*-flag.txt` files contain exercise validation output.

## Requirements

- Linux and Bash, with standard GNU utilities such as `diff`, `cut`, `sort`, `find`, `sed`, `ls`, `awk`, `stat`, `gzip`, and `mv`.
- `nc` (netcat) for the service check in `6-wait_for.sh`.
- Administrator privileges for `5-cleanup.sh`, which locks user accounts.

Use a test environment and review inputs before running scripts that change files or accounts.

## Scripts

| Script | Input | What it does |
| --- | --- | --- |
| `0-logging.sh` | Output file path | Redirects both standard output and standard error to the file, replacing its existing contents. Writes two progress messages and one error message. |
| `1-compare.sh` | Colon-delimited file, such as a passwd-format file | Extracts the first field from each line and compares its current order with sorted order using `diff`. Produces no output if the two lists match; otherwise prints the differences. |
| `2-mass_rename.sh` | Directory | Renames regular `*.log` files directly inside the directory by appending `.old` (for example, `app.log` becomes `app.log.old`). Existing destinations are not overwritten. |
| `3-anonymize.sh` | Text file | Prints the file with matching IPv4 addresses replaced by `[REDACTED_IP]`. Does not modify the source file. |
| `4-heavy_files.sh` | Directory | Lists names of entries directly inside the directory whose size, as reported by `ls -l`, exceeds 1,024 bytes. |
| `5-cleanup.sh` | File containing one username per line | Checks whether each account exists, then locks its password with `usermod -L`. Reports successful locks and missing users. |
| `6-wait_for.sh` | Hostname or IP address | Checks TCP port 80 once per second with `nc -z`, printing `Waiting...` until the connection succeeds, then `Service UP!`. |
| `7-rotate.sh` | Directory | Creates a `backups` subdirectory, compresses direct `*.log` files larger than 1,024 bytes with `gzip`, and moves their `.gz` files into `backups` without overwriting existing files. Prints a message for each smaller log. |

## Usage

Run the scripts from this directory and replace sample values with your own paths and hostnames:

```bash
bash 0-logging.sh /tmp/shell-ops.log
bash 1-compare.sh /etc/passwd
bash 2-mass_rename.sh /path/to/logs
bash 3-anonymize.sh /path/to/access.log
bash 4-heavy_files.sh /path/to/directory
sudo bash 5-cleanup.sh /path/to/usernames.txt
bash 6-wait_for.sh example.com
bash 7-rotate.sh /path/to/logs
```

`6-wait_for.sh` keeps running until port 80 becomes reachable; press `Ctrl+C` to stop it. To save anonymized output, redirect it to a different file, for example `bash 3-anonymize.sh access.log > access-redacted.log`.

## Behavior and limitations

- These are focused exercises, not a unified command-line tool. Most scripts do not check that required arguments were supplied.
- `1-compare.sh` uses an unquoted input path, so paths containing spaces or shell wildcard characters may fail.
- `4-heavy_files.sh` parses `ls -l` output. Names containing whitespace or unusual characters may not be printed accurately.
- `5-cleanup.sh` changes account password state on the host. Locking a password does not necessarily terminate existing sessions or disable every other authentication method.
- `7-rotate.sh` removes the original log when `gzip` succeeds. If the destination archive already exists, `mv -n` leaves the new `.gz` file in the source directory.

## Repository layout

```text
0-logging.sh … 7-rotate.sh   Exercise scripts
0-flag.txt  … 7-flag.txt    Validation outputs
README.md                   Project documentation
```
