# Linux Fundamentals

A collection of nine Bash exercises covering Linux identity, file discovery, text search, ownership, permissions, immutable files, and basic system administration. Each numbered script is an independent exercise; the matching `*-flag.txt` files contain its validation output.

## Requirements

- Linux with Bash and standard GNU command-line tools (`find`, `grep`, `ls`, `awk`, `sort`, `uniq`, and `head`).
- An existing directory or file to use as input for the relevant scripts.
- Root privileges for exercises that change ownership or system configuration. `chattr` also requires a filesystem that supports the immutable attribute.

Run the scripts in a disposable lab environment. Several scripts make privileged changes, and exercise 5 deletes the file you pass to it.

## Exercises

| Script | Purpose | Argument | Effect |
| --- | --- | --- | --- |
| `0-its_me.sh` | Print the current user name. | None | Prints the result of `whoami`. |
| `1-find_complex.sh` | Find regular files larger than 1 MiB, modified within the last seven days, excluding names ending in `.gz`. | Search directory | Prints matching paths; suppresses `find` errors. |
| `2-grep_secrets.sh` | Find files containing the literal text `password =`. | Search directory | Prints matching file paths; suppresses `grep` errors. |
| `3-stats.sh` | Find the most common owner among entries listed directly in a directory. | Directory | Prints the count and owner. |
| `4-suid_hunter.sh` | Find regular files with the SUID bit set. | Search directory | Prints matching paths. |
| `5-unlock.sh` | Remove the immutable attribute from a file, then delete it. | File path | Deletes the file if `chattr -i` succeeds. |
| `6-setup_shared.sh` | Create a shared directory owned by `root` and a specified group. | Directory path, group | Adds group read/write/execute, setgid, and sticky permissions. |
| `7-audit_gateway.sh` | Install a root-run command that reads `/var/www/html/secret_config.php`, and grant one user passwordless `sudo` access to it. | User name | Writes `/usr/local/bin/audit-read-secret` and `/etc/sudoers.d/audit`. |
| `8-log_policy.sh` | Create a root-owned log directory for a specified group and write a logrotate rule. | Directory path, group | Sets mode `2750` and writes `/etc/logrotate.d/app`. |

## Usage

Run each script with Bash from this directory. For example:

```bash
bash 0-its_me.sh
bash 1-find_complex.sh /path/to/search
bash 2-grep_secrets.sh /path/to/search
bash 3-stats.sh /path/to/directory
bash 4-suid_hunter.sh /path/to/search
```

The following exercises change files or system configuration. Replace the sample paths and names with values from your lab, and review each script before running it:

```bash
sudo bash 5-unlock.sh /path/to/immutable-file
sudo bash 6-setup_shared.sh /path/to/shared-directory groupname
sudo bash 7-audit_gateway.sh username
sudo bash 8-log_policy.sh /path/to/log-directory groupname
```

## Implementation notes

- The scripts are small, task-specific exercises. They do not validate arguments or provide a common command-line interface.
- `3-stats.sh` parses `ls -l` output and counts only entries in the given directory, not its subdirectories.
- `6-setup_shared.sh` and `8-log_policy.sh` use unquoted path arguments. Paths containing spaces or shell glob characters may fail.
- `7-audit_gateway.sh` overwrites its installed command and sudoers file. Its rule grants passwordless access to a command that prints the specified secret configuration file. Use only in an authorized lab.

## Repository layout

```text
0-its_me.sh … 8-log_policy.sh   Exercise scripts
0-flag.txt  … 8-flag.txt        Validation outputs
README.md                       Project documentation
```
