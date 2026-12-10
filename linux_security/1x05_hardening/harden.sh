#!/bin/bash

# 1. Root privileges and shell environment.
if [[ "$EUID" -ne 0 ]]; then
    echo "Error: This script must be run as root." >&2
    exit 1
fi
set -euo pipefail
umask 077
export PATH='/usr/sbin:/usr/bin:/sbin:/bin'
BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

# 2. Load configuration.
if [[ ! -f "$BASE_DIR/config/harden.cfg" || ! -r "$BASE_DIR/config/harden.cfg" ]]; then
    echo "Error: Invalid configuration file." >&2
    exit 1
fi
source "$BASE_DIR/config/harden.cfg"
if [[ -z "${LOG_FILE:-}" ]]; then
    echo "Error: LOG_FILE is missing or empty." >&2
    exit 1
fi

# 3. Logging.
log() {
    local timestamp
    if ! timestamp=$(date -u '+%FT%TZ'); then
        echo "Error: Failed to generate timestamp." >&2
        exit 1
    fi
    if ! printf '[%s] %s\n' "$timestamp" "$1" >> "$LOG_FILE"; then
        echo "Error: Failed to write to the log file." >&2
        exit 1
    fi
}

# 4. Common configuration functions.
verify_config_files() {
    local rule_id="$1" file
    shift
    for file in "$@"; do
        if [[ ! -f "$file" || ! -r "$file" || -L "$file" ]]; then
            log "ERROR [$rule_id] Unable to access $file"
            return 1
        fi
    done
}

backup_config_file() {
    local file="$1" backup_file
    if ! backup_file=$(mktemp "${file}.bak.XXXXXX"); then
        return 1
    fi
    if ! cp -p "$file" "$backup_file"; then
        rm -f "$backup_file"
        return 1
    fi
    printf '%s\n' "$backup_file"
}

# Write new settings first, then preserve all unrelated lines.
# Return the temporary file path, without installing it.
prepare_policy_file() {
    local file="$1" backup_file="$2" pattern="$3" policy="$4"
    local temp_config_file
    local sed_flag="${5:-}"
    if ! temp_config_file=$(mktemp "${file}.XXXXXX"); then
        return 1
    fi
    if ! cp -p "$backup_file" "$temp_config_file" ||
       ! printf '%s\n' "$policy" > "$temp_config_file" ||
       ! sed -E "\~$pattern~${sed_flag}d" "$backup_file" >> "$temp_config_file"; then
        rm -f "$temp_config_file"
        return 1
    fi
    printf '%s\n' "$temp_config_file"
}

# Back up, prepare and install a single persistent configuration.
write_policy() {
    local rule_id="$1" file="$2" pattern="$3" policy="$4"
    local backup_file temp_config_file expected_content installed_content
    if ! verify_config_files "$rule_id" "$file"; then
        return 1
    fi
    if ! backup_file=$(backup_config_file "$file"); then
        log "ERROR [$rule_id] Backup failed: $file"
        return 1
    fi
    log "INFO [$rule_id] Backup saved: $backup_file"
    if ! temp_config_file=$(prepare_policy_file "$file" "$backup_file" "$pattern" "$policy"); then
        log "ERROR [$rule_id] Preparation failed: $file"
        return 1
    fi
    if ! expected_content=$(cat "$temp_config_file"); then
        rm -f "$temp_config_file"
        log "ERROR [$rule_id] Cannot read prepared file: $file"
        return 1
    fi
    if ! mv -f "$temp_config_file" "$file"; then
        rm -f "$temp_config_file"
        log "ERROR [$rule_id] Installation failed: $file"
        return 1
    fi
    if ! installed_content=$(cat "$file") || [[ "$installed_content" != "$expected_content" ]]; then
        if ! cp -p "$backup_file" "$file"; then
            log "ERROR [$rule_id] Rollback failed: $backup_file"
        else
            log "ERROR [$rule_id] Verification failed; backup restored: $file"
        fi
        return 1
    fi
    log "INFO [$rule_id] Configuration saved: $file"
}

# 5. Initialization and preflight checks.
log "Hardening framework initialized"
if ! verify_config_files "FRAMEWORK" "$BASE_DIR/lib/network.sh" \
    "$BASE_DIR/lib/ssh.sh" "$BASE_DIR/lib/identity.sh" "$BASE_DIR/lib/system.sh"; then
    exit 1
fi
for library in network ssh identity system; do
    if ! bash -n "$BASE_DIR/lib/$library.sh"; then
        log "ERROR [FRAMEWORK] Invalid syntax: $library"
        exit 1
    fi
done
for library in network ssh identity system; do
    if ! source "$BASE_DIR/lib/$library.sh"; then
        log "ERROR [FRAMEWORK] Failed to load $library library"
        exit 1
    fi
    log "SUCCESS [FRAMEWORK] $library library loaded"
done

# 6. Review account deletion before running any hardening.
if [[ $# -gt 1 || ( $# -eq 1 && "$1" != '--list-users' ) ]]; then
    log "ERROR [FRAMEWORK] Unknown argument"
    exit 1
fi
if ! list_cleanup_users; then
    exit 1
fi
if [[ "${1:-}" == '--list-users' ]]; then
    exit 0
fi

# 7. Apply the rules. Update packages before editing PAM and SSH.
for hardening_function in update_system remove_bloatware install_security_tools \
    configure_firewall harden_kernel configure_password_policy configure_lockout \
    harden_ssh cleanup_users lock_root_password; do
    log "INFO [FRAMEWORK] Running $hardening_function"
    if ! "$hardening_function"; then
        log "ERROR [FRAMEWORK] Failed: $hardening_function"
        exit 1
    fi
done
log "SUCCESS [FRAMEWORK] Configured rules completed; review state and pending live tests"
