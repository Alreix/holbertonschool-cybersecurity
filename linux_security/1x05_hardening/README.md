# Linux Capstone — Hardening Automation

**Holberton School · Cybersecurity Specialization · Ubuntu 22.04 LTS**

## Overview

This project is a modular Bash framework for automating Linux system hardening and producing an audit report. System hardening reduces the attack surface of a machine by restricting unnecessary access, enforcing authentication policies, removing unwanted software, and maintaining secure system configurations.

The framework translates the educational STIG-2024 policy supplied by Holberton into repeatable configuration changes. It separates policy values from implementation logic, verifies the results of its operations, and records timestamped events for troubleshooting and auditing.

The project covers three tasks:

| Task | Purpose |
| --- | --- |
| 0 — Engineering Standards & Architecture | Build a maintainable framework with centralized configuration, logging and a root privilege check. |
| 1 — The Hardening Policy | Apply network, SSH, identity and system security rules. |
| 2 — Audit & Verification | Generate a summary of the current execution, its observed results, warnings, errors and compliance status. |

## Table of Contents

- [Project structure](#project-structure)
- [Architecture and execution flow](#architecture-and-execution-flow)
- [Hardening policy](#hardening-policy)
- [Installation](#installation)
- [Configuration](#configuration)
- [Usage](#usage)
- [Logging and audit report](#logging-and-audit-report)
- [Limitations and safety considerations](#limitations-and-safety-considerations)
- [References](#references)

## Project structure

```text
linux_security/1x05_hardening/
├── README.md
├── harden.sh
├── config/
│   └── harden.cfg
├── lib/
│   ├── network.sh
│   ├── ssh.sh
│   ├── identity.sh
│   └── system.sh
└── audit_report.txt       # Generated in the current working directory
```

The tree assumes that the framework is executed from the project directory. The system log is stored separately at `/var/log/hardening.log`.

| File | Responsibility |
| --- | --- |
| `harden.sh` | Entry point. Checks root privileges, loads configuration and libraries, provides shared helpers, executes the rules and returns the overall status. |
| `config/harden.cfg` | Centralizes policy values, target paths, SSH settings, password requirements and package lists. |
| `lib/network.sh` | Builds the persistent firewall policy and configures IPv4 kernel settings. |
| `lib/ssh.sh` | Prepares, validates and installs the SSH server configuration. |
| `lib/identity.sh` | Configures password quality and failed-login protection, previews and removes unauthorized accounts, and locks the root password. |
| `lib/system.sh` | Updates packages, removes unwanted software, installs security tools and generates the audit summary. |
| `audit_report.txt` | Generated report describing the results of the latest execution. |

## Architecture and execution flow

The framework uses a modular architecture: configuration defines **what** the policy requires, libraries define **how** to apply it, and the entry point controls **when** each operation runs.

```mermaid
flowchart TD
    A["Run harden.sh"] --> B{"Running as root?"}
    B -->|No| C["Exit 1"]
    B -->|Yes| D["Load config/harden.cfg"]
    D --> E["Initialize log and load libraries"]
    E --> F{"Account preview requested?"}
    F -->|Yes| G["List cleanup candidates and exit"]
    F -->|No| H["Capture initial package state"]
    H --> I["System: update, remove and install packages"]
    I --> J["Network: save firewall and kernel policies"]
    J --> K["Identity: password policy and lockout"]
    K --> L["SSH: validate and save configuration"]
    L --> M["Identity: account cleanup and root password lock"]
    M --> N["Generate audit_report.txt"]
    N --> O{"Overall status"}
    O -->|PASS| P["Exit 0"]
    O -->|FAIL| Q["Exit 1"]
    E -.-> R["/var/log/hardening.log"]
    I -.-> R
    J -.-> R
    K -.-> R
    L -.-> R
    M -.-> R
    R -.-> N
```

Package operations run first so that the password-quality dependency is available before PAM configuration. Individual rule failures are recorded without preventing the remaining independent rules from running. Critical initialization or logging failures can stop the framework immediately.

### Shared configuration helpers

`harden.sh` provides reusable functions to check target files, create backups, prepare temporary configuration files and replace existing policy directives. The replacement process preserves unrelated configuration lines and avoids repeatedly appending active directives. SSH configuration is validated before installation. The firewall policy is an exception: it is rewritten directly and its saved content is checked.

## Hardening policy

### Network — `lib/network.sh`

| Rule | Purpose and implementation |
| --- | --- |
| N-01 | Write `/etc/hardening/firewall.rules` with deny incoming and allow outgoing as the default policies. |
| N-02 | Allow the configured SSH TCP port and optionally HTTP/HTTPS, controlled by the configuration file. |
| N-03 | Save `net.ipv4.ip_forward=0` and `net.ipv4.icmp_echo_ignore_all=1` in `/etc/sysctl.conf`. |

`configure_firewall()` builds the policy as a Bash array, with one file directive per element. The incoming policy denies connections by default, while the outgoing policy allows them. Using the default configuration, the saved policy is:

```ini
DEFAULT_INPUT=deny
DEFAULT_OUTPUT=allow
ALLOW_TCP=22
ALLOW_TCP=80
ALLOW_TCP=443
```

This is a persistent policy file, not an active firewall ruleset. The lab does not require the framework to activate a firewall service. Kernel settings are saved and checked without runtime writes.

### SSH — `lib/ssh.sh`

SSH (Secure Shell) provides encrypted remote access. The framework restricts authentication to reduce the risk of password-based attacks and direct privileged logins.

| Rule | Purpose and implementation |
| --- | --- |
| S-01 | Set `PasswordAuthentication no` and `PubkeyAuthentication yes`. |
| S-02 | Set `PermitRootLogin no`. |

The module also configures the SSH port and `KbdInteractiveAuthentication no`. The `ALLOWED_SSH_USERS` array is optional: when empty, the framework adds no new `AllowUsers` restriction and preserves existing directives in the main configuration. When populated, it replaces those directives with the specified existing, non-root accounts. Public-key authentication and the ban on direct root login apply in either case. It backs up `/etc/ssh/sshd_config`, checks the prepared configuration with `sshd -t` and `sshd -T`, and installs it after validation. The installed file is checked again. With `RELOAD_SSH=0`, the service is not reloaded by default, so its running state may still use the previous configuration.

### Identity — `lib/identity.sh`

PAM (Pluggable Authentication Modules) provides configurable authentication and password-management mechanisms for Linux services.

| Rule | Purpose and implementation |
| --- | --- |
| I-01 | Require a minimum of 12 characters and at least one uppercase letter, lowercase letter, digit and special character using `pam_pwquality`. Set the default maximum password age to 90 days in `/etc/login.defs`. |
| I-02 | Configure `pam_faillock` in `/etc/pam.d/common-auth` and set `deny = 5` in `/etc/security/faillock.conf`. |
| I-03 | Identify local users with UID greater than 1000 who do not belong to `sudo` or `wheel`, then remove eligible accounts and verify their absence. |
| I-04 | Lock the root password with `passwd -l root` when necessary and check for status `L` using `passwd -S root`. |

The module checks that `pam_pwquality` runs before `pam_unix`, and that the authentication stack matches the supported Ubuntu layout before changing it. The failed-login configuration checks existing lockouts (`preauth`), records failed attempts (`authfail`) and clears the failure counter after a permitted successful authentication (`authsucc`).

The password rule sets `minlen=12` and requires uppercase, lowercase, digit and special characters. It retains `enforce_for_root`. `pam_pwquality` rejects weak passwords by default (`enforcing=1`); this option is not written explicitly in the PAM rule, and a global `pwquality.conf` setting can change the effective behavior. The saved PAM configuration describes the intended policy; live authentication behavior also depends on the active system state. `PASS_MAX_DAYS` applies to newly created accounts and does not change existing accounts retroactively.

Account cleanup excludes the reserved `nobody` UID (65534) and refuses the cleanup if an eligible target is named in `ALLOWED_SSH_USERS` or by `SUDO_USER`. The account list is logged before any deletion. `userdel` is called without `-r` or `-f`. With an empty SSH list, accounts named only in pre-existing `AllowUsers` directives are not automatically protected from cleanup; review candidates and administrative access before running the full framework.

### System — `lib/system.sh`

| Rule | Purpose and implementation |
| --- | --- |
| H-01 | Refresh APT package indexes and upgrade packages non-interactively, preserving existing configuration files when applicable. |
| H-02 | Remove `telnet`, `ftp` and `netcat-traditional` if installed, then verify their absence. |
| H-03 | Install `auditd` and `fail2ban` and verify their package status. |

`libpam-pwquality` is also installed as a dependency for I-01. The framework verifies package installation status rather than assuming that a successful command alone proves the expected state.

## Installation

### Requirements

- An authorized, disposable Ubuntu 22.04 LTS Holberton lab.
- Bash, standard GNU command-line utilities, APT, `dpkg`, OpenSSH server and the expected local PAM configuration.
- Root privileges or explicit sudo permission to execute `harden.sh`.
- Access to the configured package repositories.
- An existing SSH key-based connection and an authorized recovery method before changing SSH settings.

Do not run the framework on a personal workstation or an unapproved production server. It upgrades and removes packages, changes authentication settings and deletes eligible local accounts.

### Clone and prepare the project

On the local workstation:

```bash
git clone https://github.com/Alreix/holbertonschool-cybersecurity.git
cd holbertonschool-cybersecurity/linux_security
```

Transfer the project to the authorized lab. Replace `LAB_IP` with the assigned address:

```bash
scp -r 1x05_hardening student@LAB_IP:~/
ssh student@LAB_IP
```

On the lab, when the expected destination does not already exist:

```bash
mv ~/1x05_hardening ~/hardening
cd ~/hardening
chmod +x harden.sh
```

The Holberton lab may authorize only `/home/student/hardening/harden.sh` through sudo. Use `sudo -n -l` to inspect the available permissions; do not modify sudo rules to run this project. The framework installs the required security packages during execution, so they do not need to be installed separately beforehand.

## Configuration

Review `config/harden.cfg` before running the framework. Its configuration values are:

| Variable | Default | Description |
| --- | --- | --- |
| `SSH_PORT` | `22` | SSH port used in the firewall policy and SSH configuration. |
| `FIREWALL_RULES_FILE` | `/etc/hardening/firewall.rules` | Persistent firewall policy path. |
| `SYSCTL_FILE` | `/etc/sysctl.conf` | Persistent IPv4 settings path. |
| `SSHD_CONFIG_FILE` | `/etc/ssh/sshd_config` | SSH server configuration path. |
| `ALLOWED_SSH_USERS` | `()` | Optional SSH user restriction; an empty array preserves existing `AllowUsers` directives. |
| `ALLOW_HTTP`, `ALLOW_HTTPS` | `1`, `1` | Enable the corresponding TCP ports (`1` = enabled). |
| `HTTP_PORT`, `HTTPS_PORT` | `80`, `443` | HTTP and HTTPS TCP ports. |
| `DEFAULT_INPUT`, `DEFAULT_OUTPUT` | `deny`, `allow` | Default firewall policies. |
| `SSH_PASSWORD_AUTH`, `SSH_PUBKEY_AUTH` | `no`, `yes` | SSH password and public-key authentication. |
| `SSH_PERMIT_ROOT_LOGIN`, `SSH_INTERACTIVE_AUTH` | `no`, `no` | SSH root and keyboard-interactive authentication. |
| `IP_FORWARD`, `ICMP_ECHO_IGNORE_ALL` | `0`, `1` | Persistent IPv4 kernel values. |
| `PASS_MIN_LEN` | `12` | Minimum password length. |
| `PAM_PASSWORD_FILE`, `PAM_AUTH_FILE` | `/etc/pam.d/common-password`, `/etc/pam.d/common-auth` | PAM policy files. |
| `LOGIN_DEFS_FILE`, `FAILLOCK_CONFIG_FILE` | `/etc/login.defs`, `/etc/security/faillock.conf` | Password age and failed-login settings. |
| `PASSWD_FILE` | `/etc/passwd` | Local account database used during account cleanup. |
| `PAM_MODULES_PACKAGE` | `libpam-modules` | Package containing the required PAM modules. |
| `PASS_ENFORCE_FOR_ROOT` | `enforce_for_root` | Enforces password quality when root changes a password. |
| `PASS_UPPERCASE`, `PASS_LOWERCASE`, `PASS_DIGIT`, `PASS_SPECIAL` | `-1` each | Require at least one character from each category. |
| `PASS_MAX_DAYS` | `90` | Default maximum password age for new accounts. |
| `FAIL_LOCK_ATTEMPTS` | `5` | Failed-authentication threshold. |
| `USER_UID_MIN` | `1000` | Accounts above this UID are considered for cleanup. |
| `RESERVED_UID`, `ADMIN_GROUPS` | `65534`, `sudo` or `wheel` | Reserved account and administrative group exclusions. |
| `BLOATWARE_PACKAGES` | `telnet ftp netcat-traditional` | Packages to remove. |
| `SECURITY_PACKAGES` | `auditd fail2ban` | Required security tools. |
| `PASSWORD_QUALITY_PACKAGE` | `libpam-pwquality` | PAM password-quality dependency. |
| `RELOAD_SSH` | `0` | Keep the SSH reload disabled in the lab. |
| `LOG_FILE` | `/var/log/hardening.log` | Persistent execution log. |
| `AUDIT_REPORT` | `audit_report.txt` | Audit report path relative to the current working directory. |

To restrict SSH to named accounts, set the array to existing users with nonzero UIDs. For example, `ALLOWED_SSH_USERS=('example_operator' 'example_auditor')` uses two fictitious account names; replace them with real accounts on the target server. An empty array imposes no new user restriction, but it does not guarantee that every account can log in or that working administrative access exists. The configuration also defines the target system file paths and SSH authentication directives. Library paths are resolved relative to the location of `harden.sh`, whereas the audit report is written in the current working directory. Configuration and library files must be trusted because they are sourced and executed with root privileges.

## Usage

Preview accounts eligible for removal before applying the policy:

```bash
sudo ./harden.sh --list-users
```

This optional mode lists candidates without deleting them or running the full hardening procedure. It writes log entries but does not generate a full audit report.

Run the complete hardening procedure:

```bash
sudo ./harden.sh
echo $?
```

| Exit code | Meaning |
| --- | --- |
| `0` | The executed rules and report generation completed successfully. |
| `1` | A framework, hardening or report-generation error was detected. |

Review the report and log:

```bash
cat audit_report.txt
cat /var/log/hardening.log
```

File permissions for newly created files depend on the execution environment. If a file is not readable with the authorized account, use the framework's evidence or request authorized assistance rather than bypassing access controls.

## Logging and audit report

### Execution log

The `log()` function appends UTC timestamps and operation messages to `/var/log/hardening.log`. The first logged message for each execution is:

```text
[YYYY-MM-DDTHH:MM:SSZ] Hardening framework initialized
```

The log records configuration changes, observed states, successful operations, warnings and errors. It retains previous executions for troubleshooting.

### Audit report

At the end of the full hardening procedure, `generate_audit_report()` in `lib/system.sh` creates `audit_report.txt` in the current working directory. The report uses the current execution's log evidence, reads the saved firewall policy and compares package states before and after hardening. Successful account removals recorded by the framework are counted and listed.

| Level | Meaning |
| --- | --- |
| `[INFO]` | A completed operation or observed state. |
| `[WARN]` | A non-blocking warning recorded during execution. |
| `[ERROR]` | A failed operation or a verification problem. |

The report distinguishes newly installed or removed packages from those already in the required state. Its final `COMPLIANCE STATUS` is `PASS` or `FAIL` according to the framework's results and report checks. It is regenerated on each full execution rather than appended to the previous report.

Illustrative excerpt of the report format, not a captured execution:

```text
===============================================
 HARDENING AUDIT REPORT - YYYY-MM-DD HH:MM:SS
===============================================

[INFO] [H-03] Package present: auditd
[INFO] [N-03] Persistent: net.ipv4.ip_forward=0
[INFO] [N-03] Persistent: net.ipv4.icmp_echo_ignore_all=1
[INFO] [SSH] Configured port: 22; no new AllowUsers restriction configured
[INFO] [SSH] Configuration saved; service not reloaded (lab mode)
[INFO] [I-04] Root password status: L (locked)

[INFO] Firewall policy: /etc/hardening/firewall.rules
DEFAULT_INPUT=deny
DEFAULT_OUTPUT=allow
ALLOW_TCP=22
ALLOW_TCP=80
ALLOW_TCP=443

[INFO] 0 unauthorized users removed.
[INFO] Already installed: auditd
[INFO] Already installed: fail2ban
[INFO] Already absent: telnet

===============================================
 COMPLIANCE STATUS: PASS
===============================================
```

A successful report describes the scope checked by the framework. It is not a certification of the entire machine. Critical failures before report generation may prevent a report from being produced.

## Limitations and safety considerations

| Area | Limitation |
| --- | --- |
| Scope | Implements the educational policy supplied by Holberton, not the complete official STIG or a general-purpose production hardening solution. |
| Firewall and kernel | The firewall policy is not activated and IPv4 kernel settings are not applied at runtime. No active filtering or ping behavior is claimed. |
| SSH | Reloading is disabled by default. Configuration checks do not establish the running service state, and complex conditional SSH configurations require manual review. |
| PAM | Supports the expected local Ubuntu authentication stack. Custom stacks require manual review. |
| Password expiration | `PASS_MAX_DAYS` in `/etc/login.defs` defines the default for new accounts. Existing accounts are not retroactively changed, avoiding immediate expiration of old passwords. |
| Account cleanup | Account deletion is destructive and is limited to eligible local accounts. Home directories are not explicitly removed. Always review the candidates first. |
| Root password | Locking the root password is not the same as disabling every possible form of root access. SSH root access is controlled separately. |
| Package management | Ordinary APT upgrades may leave packages pending. Installing security tools does not configure or verify their running services. |
| Backups | SSH, sysctl and PAM-related files are backed up; the firewall file is rewritten directly. Backups accumulate and there is no global rollback. |
| Audit | The report relies partly on recorded framework evidence. It does not independently exercise every security mechanism or guarantee a report after an early fatal failure. |

The lab account has restricted sudo permissions. Do not circumvent them.

## References

- [Ubuntu 22.04 — sshd_config(5)](https://manpages.ubuntu.com/manpages/jammy/man5/sshd_config.5.html)
- [Ubuntu 22.04 — sshd(8)](https://manpages.ubuntu.com/manpages/jammy/man8/sshd.8.html)
- [Ubuntu 22.04 — pam_pwquality(8)](https://manpages.ubuntu.com/manpages/jammy/en/man8/pam_pwquality.8.html)
- [Ubuntu 22.04 — pwquality.conf(5)](https://manpages.ubuntu.com/manpages/jammy/man5/pwquality.conf.5.html)
- [Ubuntu 22.04 — pam_faillock(8)](https://manpages.ubuntu.com/manpages/jammy/man8/pam_faillock.8.html)
- [Ubuntu 22.04 — login.defs(5)](https://manpages.ubuntu.com/manpages/jammy/man5/login.defs.5.html)
- [Ubuntu 22.04 — sysctl(8)](https://manpages.ubuntu.com/manpages/jammy/man8/sysctl.8.html)
- [Ubuntu 22.04 — apt-get(8)](https://manpages.ubuntu.com/manpages/jammy/man8/apt-get.8.html)
- [GNU Bash Reference Manual](https://www.gnu.org/software/bash/manual/bash.html)

---

Developed as part of the Holberton School Cybersecurity specialization.
