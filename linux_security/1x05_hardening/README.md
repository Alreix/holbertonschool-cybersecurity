# Linux Capstone — Hardening Automation

Holberton School — `linux_security/1x05_hardening` (Ubuntu 22.04).

## Architecture

- `harden.sh`: root check, log function, shared file helpers, preflight checks and orchestration.
- `config/harden.cfg`: policy values, paths, package lists and activation choices.
- `lib/network.sh`: persistent firewall policy, persistent and runtime kernel settings.
- `lib/ssh.sh`: SSH port, allowed users, authentication and root access.
- `lib/identity.sh`: password quality, expiration, failed-login limits and account cleanup.
- `lib/system.sh`: package updates, removals and installation.

The first message for each invocation is `Hardening framework initialized`.
Actions, errors and observed state are recorded in `/var/log/hardening.log`.
Each existing configuration is backed up before replacement. Backups have unique
names and are retained for manual recovery. Temporary files are prepared before
installation. A failed verification in the shared writer or SSH validation triggers
an attempted rollback. There is no global transaction across the entire framework.

## Before running (authorized lab only)

**Do not run this project on your personal computer.** It changes authentication,
network settings, packages and accounts. Use a disposable lab or VM with a recovery
console/snapshot and a working administrative login. Ensure the project and its
parent directories are trusted before running any code as root.

1. Check the current SSH access account and port, and test key-based access before
   disabling password authentication. `student` and port `22` are initial config
   choices, not verified values for your specific lab. Review `ALLOWED_SSH_USERS`.
2. Review the real PAM configuration. This implementation supports the ordinary
   Ubuntu local `pam_unix` authentication stack (optionally with `pam_cap`), not
   arbitrary LDAP/SSSD/MFA/custom stacks. It refuses unknown auth stacks. It also
   expects `pam_pwquality` to be active before `pam_unix` in common-password after
   package installation. Do not bypass these guards if the lab differs.
3. Review any SSH `Include` or `Match` rules. Global `sshd -T` is not proof of all
   conditional configurations. A Match in the main file is rejected. Included
   conditional rules require manual review.
4. Check whether expiration of existing passwords would disrupt administrative
   access. `chage -M` may require an immediate password change for an old password.
5. Review the cleanup list before the full run:

```bash
bash -n harden.sh
for file in lib/*.sh; do bash -n "$file"; done
sudo ./harden.sh --list-users
```

The preview writes to the log but does not modify system configurations or accounts.
The full script runs without a manual confirmation. It lists and logs all selected
accounts before hardening and checks the list again before deletion. It refuses to
delete a configured SSH user or invoking sudo user. Review the optional preview
before running in the authorized lab.
`nobody` (reserved UID 65534) is deliberately excluded. `userdel` does not use `-r`
or `-f`. Account deletion is not reversible by restoring configuration backups.
If the list is wrong or an access account conflicts with the policy, stop and
resolve it with the lab owner/instructor; do not bypass the guard.

## Execution

After the preceding checks, only in the authorized lab:

```bash
sudo ./harden.sh
```

System package changes run first so that dependencies are available before PAM
edits. The script stops at a failed module; earlier successful actions remain.
The package dependency `libpam-pwquality` is installed in H-03 as well as the two
required security tools. `apt-get` retains locally modified package configuration
files during upgrades/installation, and does not prompt through debconf.

### Activation choices

- Firewall: only the persistent policy file is written, as required by the lab.
- Kernel: `/etc/sysctl.conf` is written first, then only the two targeted keys are
  applied with `sysctl -w` and checked with `sysctl -n`. This is not a runtime-only
  implementation. If the authorized lab restricts sysctl writes, discuss with the
  instructor; `APPLY_KERNEL=0` explicitly defers runtime activation and logs a warning.
- SSH: `RELOAD_SSH=0` is the safe lab default, because the task explicitly allows
  the daemon not to be restarted. After confirming a recovery console, the new
  port and key access, `RELOAD_SSH=1` enables validated reload and rollback on a
  reload failure. A successful reload still requires testing a new connection.
- PAM: the configuration is read during authentication/password changes. No service
  reload is needed for the typical PAM consumers, but actual tests are mandatory.

## Verify the observed state (Axel's guidance)

Use the actual results, not just commands or success messages, in the report.
The following are checks to perform in the lab; they are not claimed test results.

| Rule | Read-only check / evidence |
| --- | --- |
| N-01/N-02 | `cat /etc/hardening/firewall.rules` — compare ports and policies with the config. No running firewall required. |
| N-03 | `grep -E '^(net.ipv4.ip_forward\|net.ipv4.icmp_echo_ignore_all)=' /etc/sysctl.conf` and `sysctl net.ipv4.ip_forward net.ipv4.icmp_echo_ignore_all` — persistent and live values. |
| S-01/S-02 | `sudo sshd -t`; `sudo sshd -T` — inspect port, allowusers, passwordauthentication, pubkeyauthentication, permitrootlogin and kbdinteractiveauthentication. These are configuration checks, not a proof of a running daemon's current settings. |
| I-01 | Inspect active `pam_pwquality` line in `common-password`; inspect `PASS_MAX_DAYS` in `login.defs`; `sudo chage -l USER` for existing regular users. |
| I-02 | Inspect `common-auth` and `faillock.conf`; `sudo faillock --user USER` after an authorized authentication test. |
| I-03 | `sudo ./harden.sh --list-users` — should show no remaining targeted accounts; check protected accounts still exist. |
| I-04 | `sudo passwd -S root` — status `L`. |
| H-01 | `apt list --upgradable` — check for remaining upgrades; ordinary upgrade can leave held packages. |
| H-02/H-03 | `dpkg -s telnet ftp netcat-traditional auditd fail2ban` — inspect each package's status individually. |

### Test PAM safely

Use a disposable local test account and a recovery console. Create the test account
only in a disposable/authorized lab, and remove it after the tests. Do not use the
student/admin account to test lockout.

- From a non-root session, test `passwd` for the test account with a weak new
  password; it must be rejected. Then test a sufficiently strong unique password.
- From a different non-root session, try `su - TESTUSER` with an incorrect password.
  It must fail. Confirm that a correct password works before lockout, then make
  five consecutive incorrect attempts. Inspect `sudo faillock --user TESTUSER`.
  The correct password should now be refused while the lock is active.
- From the recovery/admin console, reset the test account tally using
  `sudo faillock --user TESTUSER --reset` and verify successful authentication again.
- Never put test passwords in logs, shell history, screenshots or the report.

`pam_faillock` applies to services that use this PAM authentication stack; it does
not count all public-key SSH failures. The configured lockout interval/unlock time
and the default root exemption are not changed by this project. A standard local
stack is required. Test actual SSH key and password authentication separately after
an approved reload, with the original session still open.

### Idempotence

Run twice in the authorized lab after checking the first run. Compare the persistent
configuration contents, package/account state and actual authentication results. The
script may create another backup and log entries, and apt repositories can change;
configuration directives must not duplicate. Backup retention is a future production
concern. No global rollback is promised for apt, kernel runtime writes, account
aging or user deletion.

## Validation performed during preparation

Bash syntax was checked on all scripts and configuration. Temporary fixture files
were used to test network, SSH and identity functions twice, preservation of
unrelated settings, selected account listing, simulated account
removal, simulated root locking, SSH validation failure, custom PAM refusal and
log timestamps. System-facing commands were simulated in these tests. No real
package installation, SSH daemon, PAM password login, kernel change or real user
deletion was tested. Lab results must be recorded separately.

## References (Ubuntu 22.04)

- [pam_pwquality](https://manpages.ubuntu.com/manpages/jammy/en/man8/pam_pwquality.8.html)
- [pam_faillock](https://manpages.ubuntu.com/manpages/jammy/man8/pam_faillock.8.html)
- [faillock.conf](https://manpages.ubuntu.com/manpages/jammy/man5/faillock.conf.5.html)
- [login.defs](https://manpages.ubuntu.com/manpages/jammy/fr/man5/login.defs.5.html)
- [sshd_config](https://manpages.ubuntu.com/manpages/jammy/man5/sshd_config.5.html)
- [sshd](https://manpages.ubuntu.com/manpages/jammy/man8/sshd.8.html)
- [sysctl](https://manpages.ubuntu.com/manpages/jammy/man8/sysctl.8.html)

This implements the supplied educational policy, not the complete official STIG.
