# Sentinel — Linux Security Automation

Sentinel is a Bash security agent that runs periodic checks on a Linux host. It checks configured processes, compares critical files with trusted copies, inspects listening TCP ports, and writes JSON events to `/var/log/sentinel.log`. A systemd timer runs the agent every five minutes.

This project is part of the `linux_security/1x04_security_automation` exercise.

## Repository contents

| File | Purpose |
| --- | --- |
| `sentinel.sh` | Loads configuration and performs the three security checks. |
| `sentinel.conf` | Defines monitored services, files, and allowed TCP ports. |
| `sentinel.service` | Runs the agent once as root from `/opt/sentinel`. |
| `sentinel.timer` | Schedules the service after boot and after each activation. |
| `setup_persistence.sh` | Installs, enables, and starts the systemd timer. |
| `0-flag.txt`–`4-flag.txt` | Exercise flag artifacts; they are not used by the agent. |

## Build order and how each stage depends on the previous one

The stages below follow the project's implementation history. Build and configure them in this order so each check has the inputs it needs.

1. **Create the configuration loader.** `sentinel.sh` reads `./sentinel.conf` from its current working directory. It exits if the file is missing, unreadable, or cannot be sourced, and verifies that `SERVICES`, `FILES_TO_WATCH`, and `ALLOWED_PORTS` are defined. Define these Bash arrays in `sentinel.conf` before running the agent.
2. **Add service monitoring.** `check_services` loops over `SERVICES`, uses `pgrep -f` to look for each configured string, and logs an `OK` result when it finds a match. If it finds no match, it runs that string as a shell command with `eval` and records `FIXED` or `ALERT` according to the command's exit status. Choose entries carefully: each one is both a process search pattern and a command that may be executed as root.
3. **Add file integrity checks.** `check_integrity` calculates the MD5 hash of every path in `FILES_TO_WATCH` and compares it with `/var/backups/sentinel/<basename>.gold`. It restores a changed file by copying the golden file over it, then logs the outcome. Create trusted golden copies *before* the first run; missing files or hash failures produce an alert.
4. **Add the port policy check.** `check_ports` obtains listening TCP ports from `ss -lntp` and compares them with `ALLOWED_PORTS`. For a port outside the list, it attempts `ss -K sport = ":<port>"` and records the result. Set the allowlist before enabling periodic runs, especially for services needed to access the host.
5. **Add structured logging.** All checks call `log`, which appends one JSON object per event to `/var/log/sentinel.log`. Each object has `timestamp` (UTC), `component`, `target`, `status`, and `details`. This gives log collectors a line-oriented event stream.
6. **Add systemd persistence.** `sentinel.service` runs `/opt/sentinel/sentinel.sh` with `/opt/sentinel` as the working directory. `sentinel.timer` starts the service five minutes after boot and schedules another activation five minutes after the last activation. `setup_persistence.sh` copies the units to `/etc/systemd/system`, reloads systemd, and enables and starts the timer.

## Requirements

- Linux with Bash, systemd, `pgrep`, `md5sum`, `awk`, and `ss` (normally provided by `iproute2`).
- Root privileges for installation, reading and restoring protected files, writing `/var/log/sentinel.log`, and attempting socket termination.
- Trusted baseline copies of all monitored files.

## Configure and install

Review `sentinel.conf` for the target host before installing. Its sample values monitor `ssh` and `cron`, watch `/etc/passwd` and `/etc/ssh/sshd_config`, and allow TCP ports `22` and `80`. The service entries are passed to `eval` when no matching process is found; the sample values may not restart the corresponding systemd services on your distribution. Adjust them and test their behavior in your environment.

From this directory, install the agent and create the baseline files:

```bash
sudo install -d -m 755 /opt/sentinel /var/backups/sentinel
sudo install -m 755 sentinel.sh /opt/sentinel/sentinel.sh
sudo install -m 600 sentinel.conf /opt/sentinel/sentinel.conf
sudo cp /etc/passwd /var/backups/sentinel/passwd.gold
sudo cp /etc/ssh/sshd_config /var/backups/sentinel/sshd_config.gold
sudo chmod 600 /var/backups/sentinel/*.gold
```

Replace the two `cp` commands with baselines for the paths in your own `FILES_TO_WATCH` array. Use unique basenames: two monitored files named `config` would both map to `config.gold`. The baseline must come from a known good version because Sentinel copies it back when a hash differs.

Install and start the timer from this directory:

```bash
sudo bash ./setup_persistence.sh
```

The installer uses relative paths for the unit files, so run it from the directory containing `sentinel.service` and `sentinel.timer`. It does not install `sentinel.sh`, `sentinel.conf`, or the golden copies; prepare those first.

## Run and inspect

Run one check manually after configuration, then inspect the timer and logs:

```bash
sudo systemctl start sentinel.service
systemctl status sentinel.service
systemctl list-timers sentinel.timer
sudo tail -n 20 /var/log/sentinel.log
sudo journalctl -u sentinel.service -n 50
```

Example log event:

```json
{"timestamp":"2026-01-01T12:00:00Z","component":"INTEGRITY","target":"/etc/passwd","status":"OK","details":"integrity verified"}
```

## Current limitations

- Service detection uses a text match against the full process command line. A match does not prove that the intended systemd service is healthy, and the fallback command is not a guaranteed restart mechanism.
- File integrity uses MD5 and trusted local copies. It is intended for simple change detection, not tamper-proof verification; a compromised baseline undermines restoration. Copying a baseline back may also change file metadata.
- `ss -K` attempts to close matching sockets; it does not necessarily terminate the owning process or prevent it from reopening a listener. The script records an alert for an unauthorized port even when the command succeeds.
- The JSON logger inserts values without escaping special characters. Configuration values containing quotes, backslashes, or newlines can produce invalid JSON.
- The timer uses `OnBootSec` and `OnUnitActiveSec` without `Persistent=true`; it does not replay checks missed while the host was off.

Review the configuration and test on a non-production host before enabling automatic restoration or socket closure on a machine you depend on.
