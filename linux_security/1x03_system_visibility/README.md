# Linux System Visibility

A collection of 12 small Bash exercises for inspecting processes, network listeners, and system logs on Linux. Each script performs one task and prints its result to standard output, except the scripts that send signals to a process. The matching `*-flag.txt` files contain exercise validation artifacts.

## Requirements

- Linux with Bash, `ps`, `awk`, `tr`, `kill`, `ss`, `sort`, `lsof`, `date`, and `grep` available as needed by each script.
- Access to `/proc` for process environment inspection. Reading another user's environment may require elevated privileges.
- Permission to signal the target process for scripts `4` through `6`, and read access to any log file supplied to scripts `10` and `11`.

Run the examples from this directory. Scripts take positional arguments and do not provide a help option or validate all inputs.

## Scripts

| Script | Argument | Behavior |
| --- | --- | --- |
| `0-hog.sh` | None | Prints the PID and command name of the process ranked highest by CPU usage in a `ps` snapshot. |
| `1-proc_env.sh` | PID | Prints the process environment from `/proc/<PID>/environ`, one variable per line. |
| `2-zombies.sh` | None | Prints the PIDs of processes whose state is `Z` (zombie). |
| `3-parent.sh` | PID | Prints the parent PID of the specified process. |
| `4-term.sh` | PID | Sends `SIGTERM` (signal 15), requesting that the process terminate. |
| `5-kill.sh` | PID | Sends `SIGKILL` (signal 9), immediately terminating the process. |
| `6-freeze.sh` | PID | Sends `SIGSTOP`, suspending the process. |
| `7-listening.sh` | None | Prints sorted local port numbers for listening IPv4 TCP sockets. |
| `8-who_listens.sh` | TCP port | Prints the command name from the first listening process reported by `lsof` for that port. |
| `9-process_user.sh` | PID | Prints the user associated with the specified process. |
| `10-recent_logs.sh` | Log file path | Prints lines containing `sshd` whose third whitespace-separated field is at least the local time from 30 minutes ago. |
| `11-kernel.sh` | Log file path | If the file exists, prints lines containing the lowercase text `segfault`. |

## Usage

Inspect processes and network listeners:

```bash
bash 0-hog.sh
bash 1-proc_env.sh 1234
bash 2-zombies.sh
bash 3-parent.sh 1234
bash 7-listening.sh
bash 8-who_listens.sh 22
bash 9-process_user.sh 1234
```

Replace `1234` with a real PID and `22` with a TCP port. Process environments can contain secrets, so handle the output of `1-proc_env.sh` carefully.

Send a signal to a process you are authorized to manage:

```bash
bash 4-term.sh 1234
bash 5-kill.sh 1234
bash 6-freeze.sh 1234
kill -CONT 1234 # Resume a process suspended by 6-freeze.sh
```

`SIGTERM` gives a process a chance to shut down cleanly. `SIGKILL` cannot be caught or ignored and may interrupt work in progress. `SIGSTOP` pauses a process until it receives `SIGCONT`.

Search readable log files:

```bash
bash 10-recent_logs.sh /path/to/ssh.log
bash 11-kernel.sh /path/to/kern.log
```

## Limitations

- `0-hog.sh` reports a single snapshot, not sustained CPU usage.
- `7-listening.sh` includes IPv4 TCP listeners only. It prints port numbers without process names and may print the same port more than once.
- `8-who_listens.sh` returns only the first matching process, if any. Its output depends on what `lsof` can see with the current permissions.
- `10-recent_logs.sh` compares the third field as a time string (`HH:MM:SS`). It assumes that field contains a zero-padded local time and does not check the date or an upper time bound. Results can therefore be inaccurate across midnight or for other log formats.
- `11-kernel.sh` silently produces no output when the supplied path is not a regular file; its search is case-sensitive.

## Repository layout

```text
0-hog.sh ... 11-kernel.sh    Bash exercise scripts
0-flag.txt ... 11-flag.txt  Exercise validation artifacts
README.md                   Project documentation
```
