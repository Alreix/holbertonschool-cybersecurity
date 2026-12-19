# Cybersecurity — Coursework & Practical Projects

This repository gathers work completed while studying the cybersecurity specialization started at Holberton School. It includes eight learning modules: Linux fundamentals, administration and access control, system visibility, automation, hardening, network fundamentals and network services. The modules document hands-on study and the two larger projects below. This is educational work with documented limitations, not a collection of production security tools.

## Contents

- [Repository structure](#repository-structure)
- [Learning areas and tools](#learning-areas-and-tools)
- [Linux Fundamentals](#linux-fundamentals)
- [Shell Operations](#shell-operations)
- [Identity Management](#identity-management)
- [System Visibility](#system-visibility)
- [Sentinel — Security Automation](#sentinel--security-automation)
- [Linux Hardening Automation](#linux-hardening-automation)
- [Network Fundamentals](#network-fundamentals)
- [Network Services](#network-services)
- [Using the work safely](#using-the-work-safely)

## Repository structure

~~~text
linux_security/
  1x00_linux_fundamentals/
  1x01_shell_ops/
  1x02_identity_management/
  1x03_system_visibility/
  1x04_security_automation/
  1x05_hardening/
network_security/
  2x00_network_fundamentals/
  2x01_network_services/
~~~

Each module retains its own README with its exact files, requirements, behavior and limitations.

## Learning areas and tools

- **Linux security and administration:** filesystems, ownership, permissions and special bits, user and group management, SSH, sudo, PAM, password policies, processes, logs, listening ports and basic auditing.
- **Automation and hardening:** Bash scripting, configuration files, systemd services and timers, file integrity checks, structured logs, SSH and firewall settings, verification and audit reports.
- **Networking:** OSI and TCP/IP concepts, IPv4 addressing, CIDR, subnetting, routing, DNS, DHCP and network services.
- **Tools used in these modules:** Bash, GNU command-line utilities, OpenSSH, sudo, iproute2, ss, lsof, systemd, dig, nmcli, bc and traceroute. Availability varies by module and host.

These are areas studied through practical work, not claims of professional mastery.

## Linux Fundamentals

**Goal:** Build confidence with Linux identity, files, ownership and permission behavior before making security-related changes. The module explores file discovery, text search, SUID and setgid, immutable files, shared directories and log policy.

**Tools:** Bash, find, grep, awk, chattr, standard ownership/permission tools, sudo and logrotate. Some tasks change files or privileged configuration and belong in a disposable lab.

[Browse the module](linux_security/1x00_linux_fundamentals/) · [Read its documentation](linux_security/1x00_linux_fundamentals/README.md)

## Shell Operations

**Goal:** Practice Bash pipelines and routine system operations that support administration and auditing. Topics include comparing account data, renaming and archiving files, masking IP addresses, locking accounts and checking a TCP service.

**Tools:** Bash, diff, sed, awk, find, gzip, netcat and usermod. The scripts are focused learning tasks, with different effects and input requirements.

[Browse the module](linux_security/1x01_shell_ops/) · [Read its documentation](linux_security/1x01_shell_ops/README.md)

## Identity Management

**Goal:** Study how Linux accounts and access settings can be inspected and configured. The work covers UID and group audits, SSH settings, PAM password policy, password-hash checks, SSH-key onboarding and restricted sudo rules.

**Tools:** Bash, passwd/shadow-format data, id, OpenSSH, PAM, sudo and visudo. Configuration actions can affect login or privilege access; review them in a test environment.

[Browse the module](linux_security/1x02_identity_management/) · [Read its documentation](linux_security/1x02_identity_management/README.md)

## System Visibility

**Goal:** Observe processes, services, ports and logs to understand what a host is doing. Topics include /proc environments, parent and zombie processes, signals, TCP listeners, process ownership and searches of SSH or kernel log entries.

**Tools:** Bash, ps, /proc, kill, ss, lsof, awk and log files. Process environments and logs may contain sensitive data.

[Browse the module](linux_security/1x03_system_visibility/) · [Read its documentation](linux_security/1x03_system_visibility/README.md)

## Sentinel — Security Automation

**Goal:** Build an educational agent that makes selected host changes visible on a schedule. [Sentinel](linux_security/1x04_security_automation/) checks configured processes, compares selected files with trusted copies, inspects listening TCP ports and appends JSON events. A systemd timer schedules the Bash agent.

**Tools and concepts:** Bash, systemd, pgrep, md5sum, ss, structured logging, file integrity checks and basic monitoring.

~~~mermaid
flowchart LR
  T["systemd timer"] --> S["Sentinel agent"]
  C["Local configuration"] --> S
  S --> P["Process checks"]
  S --> F["File comparison"]
  S --> N["Listening ports"]
  P --> L["JSON event log"]
  F --> L
  N --> L
~~~

**Limits:** Its process recovery path can execute configured text through eval, MD5 comparisons rely on trusted local baselines, and a socket action may not stop its owning service. Sentinel is not a complete intrusion detection or endpoint protection system.

[Browse the project](linux_security/1x04_security_automation/) · [Read its setup, behavior and limitations](linux_security/1x04_security_automation/README.md)

## Linux Hardening Automation

**Goal:** Turn selected security rules into repeatable configuration and verification steps for an Ubuntu lab. [The modular Bash framework](linux_security/1x05_hardening/) uses central policy settings and separate network, SSH, identity and system modules. It logs operations and generates an audit report for review.

**Tools and concepts:** Bash, OpenSSH, sudo, PAM, firewall and package tools, modular design, configuration management, verification and audit reporting.

~~~mermaid
flowchart LR
  C["Central configuration"] --> H["Hardening runner"]
  H --> N["Network policy"]
  H --> S["SSH policy"]
  H --> I["Identity policy"]
  H --> Y["System policy"]
  N --> A["Verification, logs and audit report"]
  S --> A
  I --> A
  Y --> A
~~~

**Limits:** Actions can affect SSH access, firewall behavior, accounts or packages. The report documents a lab run; it does not certify full compliance with an official standard. There is no global rollback or production-readiness claim.

[Browse the project](linux_security/1x05_hardening/) · [Read its configuration, usage and limitations](linux_security/1x05_hardening/README.md)

## Network Fundamentals

**Goal:** Practice the arithmetic and host inspection behind IPv4 networks. The module covers binary/decimal conversions, IPv4 octets, CIDR masks, network and broadcast addresses, host-range calculations, local routes, gateways and hop counts.

**Tools:** Bash arithmetic, bc, iproute2 and traceroute. Some calculators deliberately omit input validation and have documented edge-case limits.

[Browse the module](network_security/2x00_network_fundamentals/) · [Read its documentation](network_security/2x00_network_fundamentals/README.md)

## Network Services

**Goal:** Understand how a Linux host discovers and queries network services. The module inspects local resolver and DHCP information and explores A, CNAME, MX, TXT, PTR and SOA DNS records, direct server queries, traces and authorized zone-transfer requests.

**Tools:** Bash, dig, nmcli, grep and awk. Responses depend on local configuration, network access and DNS server behavior.

[Browse the module](network_security/2x01_network_services/) · [Read its documentation](network_security/2x01_network_services/README.md)

## Using the work safely

Read the linked module README and the relevant script or configuration before running it. Use a disposable, authorized Linux lab for privileged changes, with a way to restore SSH and account access. Configuration files sourced by privileged Bash scripts must be trusted. Handle process environments, logs, validation artifacts and audit reports as potentially sensitive.

Several modules contain deliberately small learning tasks without complete input validation or portability. The results depend on the distribution, permissions, installed tools and network state.
