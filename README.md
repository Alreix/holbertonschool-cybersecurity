# Cybersecurity Coursework — Hands-on Learning

This repository records exercises and projects from my cybersecurity studies. I completed software engineering fundamentals at Holberton School and started its cybersecurity specialization; I continue learning Linux security, system administration, networking and automation. The work here is educational and should be tested only in an authorized lab.

## Learning goals

- Understand Linux accounts, permissions, processes, logs and network services.
- Practice small Bash utilities, then build modular automation with configuration, checks and audit output.
- Explain the behavior and limits of each exercise so it can be reviewed safely.

## Modules

| Module | Topics and work |
| --- | --- |
| [Linux fundamentals](linux_security/1x00_linux_fundamentals/) | Identity, file discovery, permissions, SUID, setgid, immutable files, shared directories and log policy. Nine exercises. |
| [Shell operations](linux_security/1x01_shell_ops/) | Bash pipelines, comparisons, file renaming, IP masking, account locking, TCP service checks and log archiving. Eight exercises. |
| [Identity management](linux_security/1x02_identity_management/) | UID and group auditing, SSH settings, PAM password policy, password hash checks, account onboarding and sudo rules. Eight exercises. |
| [System visibility](linux_security/1x03_system_visibility/) | Processes, /proc, signals, TCP listeners and log searches. Twelve exercises. |
| [Sentinel — security automation](linux_security/1x04_security_automation/) | Bash agent for process, file integrity and port checks, JSON event logging and systemd scheduling. |
| [Linux hardening automation](linux_security/1x05_hardening/) | Modular Bash lab framework with centralized policy, verification, logging and an audit report. |
| [Network fundamentals](network_security/2x00_network_fundamentals/) | Binary and IPv4 conversions, masks, subnet calculations, routes, gateways and hop counts. |
| [Network services](network_security/2x01_network_services/) | Resolver and DHCP inspection; DNS record, reverse, direct and trace queries; authorized AXFR requests. |

## Repository map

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

Each module has its own README with script-level notes, requirements, usage and limitations. The numbered scripts are independent exercises unless a module README says otherwise.

## Projects in more detail

### Sentinel

[Sentinel](linux_security/1x04_security_automation/) sources a local Bash configuration, looks for configured processes, compares selected files with trusted copies, and inspects listening TCP ports. It appends JSON event lines to /var/log/sentinel.log. A systemd timer schedules periodic runs.

~~~mermaid
flowchart LR
  T["systemd timer"] --> S["sentinel.sh"]
  C["sentinel.conf"] --> S
  S --> P["Process check"]
  S --> F["File comparison"]
  S --> N["Listening ports"]
  P --> L["JSON event log"]
  F --> L
  N --> L
~~~

This is a lab agent. Its process recovery path uses eval on configuration entries, the file comparison uses MD5 and trusted baselines, and the port action may not stop the owning service. Read the [Sentinel README](linux_security/1x04_security_automation/README.md) before configuring or running it.

### Linux hardening automation

[The hardening project](linux_security/1x05_hardening/) separates policy values in config/harden.cfg from network, SSH, identity and system modules. harden.sh checks privileges, applies selected lab rules, logs actions and generates an audit_report.txt summary. Its verification checks reported outcomes, but it does not certify compliance with an official benchmark or provide a general rollback.

~~~mermaid
flowchart LR
  C["harden.cfg"] --> H["harden.sh"]
  H --> N["network.sh"]
  H --> S["ssh.sh"]
  H --> I["identity.sh"]
  H --> Y["system.sh"]
  N --> A["Logs and audit report"]
  S --> A
  I --> A
  Y --> A
~~~

Some actions can remove accounts, change SSH access, alter firewall rules or install/remove packages. Review the [configuration and detailed README](linux_security/1x05_hardening/README.md) and use only a disposable, authorized Ubuntu lab.

## Tools and concepts

Bash, Linux command-line tools, GNU utilities, /proc, systemd, OpenSSH, sudo, PAM, ss, iproute2, dig, nmcli, bc and traceroute appear in the exercises. Topics include file permissions and special bits, identity and access management, password policies, process and log inspection, DNS/DHCP, IPv4 addressing, CIDR, routing, firewall fundamentals, monitoring and security automation. The use of a tool in a learning exercise is not a claim of professional proficiency.

## Usage and safety

1. Open the target module README and review the exact script and its arguments.
2. Run read-only scripts from that module directory on a Linux test system with the listed dependencies.
3. For scripts that modify users, files, SSH, PAM, sudo, firewall or package state, use a disposable authorized lab with a recovery path. Do not execute them on a workstation or server without planning the effects.
4. Keep configuration files trusted: Sentinel and the hardening framework source Bash configuration, and privileged runs can execute its contents.
5. Handle outputs carefully. Process environments, logs, DNS responses, audit reports and validation artifacts can expose sensitive information. Do not share real secrets or private infrastructure details.

Several exercises intentionally omit input validation and robust error handling. Results depend on the host distribution, permissions, installed tools and network state. The code is not production ready, a security certification, or proof of a complete hardening standard.

## References

The module READMEs link to relevant manual pages and project-specific references where they are used. For general commands, consult the local manual pages, for example man bash, man sshd_config, man systemd.timer, man dig and man ip.
