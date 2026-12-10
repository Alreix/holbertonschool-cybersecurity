# Linux Capstone — Hardening Automation

Holberton School — Tasks 0 and 1 (Ubuntu 22.04).

## Architecture

- `harden.sh`: root check, timestamped logging, shared helpers and rule execution.
- `config/harden.cfg`: policy values and paths.
- `lib/network.sh`: persistent firewall and kernel policies.
- `lib/ssh.sh`: SSH configuration and validation.
- `lib/identity.sh`: password policy, PAM lockout, user cleanup and root password lock.
- `lib/system.sh`: package updates, removals and installation.

## Usage

Run only on the authorized disposable lab, not on your personal computer.
Check the SSH port, allowed accounts and key access before running, and keep a
recovery console available. Inspect the lab's PAM stack first. The code supports
the standard local Ubuntu stack; it does not rewrite unknown PAM stacks.
Make sure the project files and parent directories are trusted before running as root.

```bash
bash -n harden.sh
for file in lib/*.sh; do bash -n "$file"; done
sudo ./harden.sh --list-users
sudo ./harden.sh
```

The preview is optional and does not delete accounts. The full script lists and logs
all target accounts before deletion, without asking for confirmation. It excludes
reserved UID 65534 (`nobody`) and refuses cleanup if a target is needed for SSH or
sudo access. `userdel` does not use `-r` or `-f`.

The first log entry per run is `Hardening framework initialized`.
Independent rules continue after a rule fails. The final exit code is 1 if any
rule failed, 0 otherwise. Critical framework errors (such as missing root privileges,
missing libraries or a log write failure) still stop execution. Each sensitive
configuration is backed up before replacement; there is no global rollback.
Backups are retained. User deletion is irreversible.

## Lab-specific activation

- Firewall: persistent policy only; the exercise does not require a running firewall.
- Kernel: write `/etc/sysctl.conf`, verify both saved values, attempt runtime writes,
  and log the actual runtime values or warnings. A read-only kernel filesystem does
  not invalidate the persistent policy or stop the other rules.
- SSH: `RELOAD_SSH=0` is the lab default; the exercise allows saving without restarting.
  Enable reload only after confirming working key access and a recovery console.
- PAM: the module order is checked before modifying the standard local Ubuntu stack.
  An unsupported stack fails the affected rule, not the entire framework.

## Verification

| Rule | Check |
| --- | --- |
| N-01/N-02 | `cat /etc/hardening/firewall.rules` |
| N-03 | `grep -E '^(net.ipv4.ip_forward\|net.ipv4.icmp_echo_ignore_all)=' /etc/sysctl.conf`; `sysctl net.ipv4.ip_forward net.ipv4.icmp_echo_ignore_all` |
| S-01/S-02 | `sudo sshd -t`; `sudo sshd -T` (saved configuration, not proof of running service state) |
| I-01 | `grep pam_pwquality /etc/pam.d/common-password`; `grep '^PASS_MAX_DAYS' /etc/login.defs`; `sudo chage -l USER` |
| I-02 | Inspect `common-auth` and `faillock.conf`; `sudo faillock --user USER` |
| I-03 | `sudo ./harden.sh --list-users`; verify protected accounts still exist |
| I-04 | `sudo passwd -S root` (status L) |
| H-01 | `apt list --upgradable` (ordinary upgrade can leave held packages) |
| H-02/H-03 | `dpkg -s telnet ftp netcat-traditional auditd fail2ban` (inspect individual package statuses) |

Read `/var/log/hardening.log` for observed results. Test a weak new password and
incorrect authentication attempts using a disposable local test account, never the
student/admin account. Verify a correct password works before lockout, then that
five failures trigger lockout; reset using `sudo faillock --user USER --reset`.
Use a non-root session for authentication tests. Remove the test account afterward.
Check SSH key/password access separately if reloading the service. Run twice and
compare persistent configurations and account/package state; backup and log entries
may accumulate. Exit code 0 is not proof of a successful live authentication test.

## References

- [pam_pwquality](https://manpages.ubuntu.com/manpages/jammy/en/man8/pam_pwquality.8.html)
- [pam_faillock](https://manpages.ubuntu.com/manpages/jammy/man8/pam_faillock.8.html)
- [login.defs](https://manpages.ubuntu.com/manpages/jammy/fr/man5/login.defs.5.html)
- [sshd_config](https://manpages.ubuntu.com/manpages/jammy/man5/sshd_config.5.html)
- [sysctl](https://manpages.ubuntu.com/manpages/jammy/man8/sysctl.8.html)

This implements the supplied educational policy, not the complete official STIG.
