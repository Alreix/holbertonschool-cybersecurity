# Linux Identity Management

Eight independent Bash exercises for auditing Linux accounts and strengthening account access. The scripts inspect passwd and shadow data, check live group memberships, update SSH and PAM settings, create an SSH-key-based account, and install a restricted sudo rule. The matching `*-flag.txt` files contain exercise validation output.

## Requirements

- Linux and Bash, with `awk`, `grep`, `sed`, `id`, and standard account-management utilities.
- A Debian or Ubuntu-style system for the configuration scripts: `apt-get`, `dpkg`, PAM, OpenSSH, `service`, and `/etc/sudoers.d` are expected.
- Administrator privileges for scripts `3`, `4`, `6`, and `7`; read access to any passwd or shadow file supplied to an audit script.
- `sudo` and `visudo` for `7-sudo_config.sh`.

Run configuration changes in an authorized test environment first. Incorrect SSH, PAM, or sudo configuration can affect access to the machine.

## Scripts

| Script | Input | What it does |
| --- | --- | --- |
| `0-audit_uid.sh` | Passwd-format file | Prints names of accounts other than `root` whose UID (field 3) is `0`. These accounts have root-equivalent numeric identity. |
| `1-audit_shells.sh` | Passwd-format file | Prints non-root accounts with UID below `1000` whose shell field ends in `sh` or `bash`. This is a simple check for system accounts with shell-like login programs. |
| `2-audit_groups.sh` | Passwd-format file | Takes names from entries with UID `1000` or higher, queries their **current host** group memberships with `id -Gn`, and prints `username:group` for membership in `disk`, `docker`, or `shadow`. |
| `3-harden_ssh.sh` | Path to an SSH server configuration file | Copies the file to `<path>.bak`, changes exact `PermitRootLogin yes` and `PasswordAuthentication yes` lines to `no`, changes exact `PubkeyAuthentication no` lines to `yes`, then checks the configuration with `sshd -t -f` and reloads the SSH service if valid. |
| `4-pw_policy.sh` | Package name; PAM configuration file | Installs the package if `dpkg` reports it missing, copies the PAM file to `<path>.bak`, inserts `pam_pwquality.so retry=3` before a matching `pam_unix.so` line if needed, and appends `minlen=12 minclass=3` to matching `pam_pwquality.so` lines. |
| `5-audit_crypto.sh` | Shadow-format file | Prints usernames whose password hash field begins with `$1$`, the prefix used by MD5-crypt hashes. |
| `6-onboard.sh` | Username; SSH public key as one argument | Creates a user with a home directory, user-private group, and `/bin/bash` shell; locks the account password; then writes the supplied key to `~/.ssh/authorized_keys` with restrictive permissions and user ownership. |
| `7-sudo_config.sh` | Username | Creates `/etc/sudoers.d/junior` for that user, allowing password-authenticated `sudo` access as root to `/usr/bin/systemctl restart apache2` and `/usr/bin/journalctl`. Checks the new file and then the full sudoers configuration with `visudo`. Refuses to replace an existing `junior` file. |

## Usage

Run from this directory. The audit scripts take files as inputs and print matching account names or memberships:

```bash
bash 0-audit_uid.sh /etc/passwd
bash 1-audit_shells.sh /etc/passwd
bash 2-audit_groups.sh /etc/passwd
sudo bash 5-audit_crypto.sh /etc/shadow
```

The following scripts change system configuration or create accounts. Replace the sample values with those for your test machine:

```bash
sudo bash 3-harden_ssh.sh /etc/ssh/sshd_config
sudo bash 4-pw_policy.sh libpam-pwquality /etc/pam.d/common-password
sudo bash 6-onboard.sh junior 'ssh-ed25519 AAAA... junior@example.com'
sudo bash 7-sudo_config.sh junior
```

Pass the **complete public key as one quoted argument** to `6-onboard.sh`. Do not pass a private key or the path to a key file; the script writes its second argument literally.

## Behavior and limitations

- The audit scripts report simple pattern matches. `2-audit_groups.sh` uses the supplied file only to select usernames; group results come from the machine where the script runs.
- `3-harden_ssh.sh` uses simple text substitutions rather than parsing SSH settings. It can change matching text in comments, while alternate values and settings in included files remain unchanged. Its `.bak` file is overwritten on subsequent runs, and a failed reload does not automatically restore the original configuration.
- `4-pw_policy.sh` expects a compatible PAM file with a `password` line containing `pam_unix.so`. Re-running it appends another `minlen=12 minclass=3` to existing `pam_pwquality.so` lines; review the file before repeating the command. Its `.bak` file is also overwritten on subsequent runs.
- `6-onboard.sh` requires a new username. It does not validate the supplied public key, and failures after account creation do not remove the account.
- `7-sudo_config.sh` writes the username into a sudoers rule without validating its syntax. It validates the rule with `visudo` before installing it; a failure can leave a temporary file in `/etc/sudoers.d`.
- Most scripts assume the required arguments are present and do not provide a help option.

## Repository layout

```text
0-audit_uid.sh … 7-sudo_config.sh   Exercise scripts
0-flag.txt     … 7-flag.txt         Validation outputs
README.md                          Project documentation
```
