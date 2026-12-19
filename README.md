# Cybersecurity Projects — Hands-on Learning

This repository contains two main projects developed while learning cybersecurity after a year of software engineering fundamentals. They explore practical Linux security problems in an educational lab. The projects are documented so their purpose, behavior and limits are clear; they are not production security products.

## Featured projects

| Project | Purpose |
| --- | --- |
| [Linux Hardening Automation](linux_security/1x05_hardening/) | Apply and verify selected security settings in a repeatable, reviewable way on a lab Ubuntu system. |
| [Sentinel — Security Monitoring](linux_security/1x04_security_automation/) | Collect periodic signals about selected processes, file changes and listening ports on a lab Linux host. |

### Linux Hardening Automation

The [hardening framework](linux_security/1x05_hardening/README.md) is a modular Bash project for applying selected network, SSH, identity and system policies. A central configuration file holds policy values; separate modules perform the changes. The framework logs outcomes, checks results and writes an audit report so the operator can review what happened.

Its purpose is to practice turning a written policy into repeatable configuration and verification steps. Some actions can change remote access, firewall behavior, accounts or installed packages. The report is a record of the lab run, not a certificate of compliance with a complete official standard. There is no global rollback.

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

### Sentinel — Security Monitoring

[Sentinel](linux_security/1x04_security_automation/README.md) is a Bash agent scheduled by a systemd timer. It looks for configured processes, compares selected files with trusted copies, checks listening TCP ports and appends JSON events to a log. The goal is to make selected host changes visible and practice monitoring automation.

Its recovery actions need careful review: a missing process entry can be executed through eval, file comparisons use MD5 and a trusted local baseline, and a socket action cannot reliably stop the owning service. Sentinel is a learning project, not a complete intrusion detection or endpoint protection system.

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

## How to explore

Start with each project's linked README. They describe the files, configuration, requirements and commands for that project. Review every setting before running privileged Bash code. Use only a disposable, authorized Linux lab with a recovery path; SSH, account, firewall and file changes can affect access to a host. Treat configuration files and generated logs or reports as potentially sensitive.

## Technologies and scope

The projects use Bash, Linux command-line tools, systemd, OpenSSH, sudo, PAM and network inspection utilities. They show project-based learning in configuration management, access control, monitoring, structured logging and verification. Their behavior depends on the host distribution and local setup; neither project is presented as production ready.
