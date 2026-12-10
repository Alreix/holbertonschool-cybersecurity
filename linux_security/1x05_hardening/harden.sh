#!/bin/bash

# ============================================================
# 1. Root privileges and shell environment
# ============================================================

if [[ "$EUID" -ne 0 ]]; then
    echo "Error: This script must be run as root." >&2
    exit 1
fi
set -uo pipefail
export PATH='/usr/sbin:/usr/bin:/sbin:/bin'
if ! BASE_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P); then
    echo "Error: Cannot determine project directory." >&2
    exit 1
fi

# ============================================================
# 2. Load and validate configuration
# ============================================================

if [[ ! -f "$BASE_DIR/config/harden.cfg" || ! -r "$BASE_DIR/config/harden.cfg" ]]; then
    echo "Error: Invalid configuration file." >&2
    exit 1
fi
if ! source "$BASE_DIR/config/harden.cfg"; then
    echo "Error: Cannot load configuration." >&2
    exit 1
fi
if [[ -z "${LOG_FILE:-}" ]]; then
    echo "Error: LOG_FILE is missing or empty." >&2
    exit 1
fi

# ============================================================
# 3. Logging
# ============================================================

# Write a UTC timestamp and a message to the configured log file.
# Stop execution if logging fails, because later results would be incomplete.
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

# ============================================================
# 4. Common configuration helpers
# ============================================================

# Check that every requested configuration file is readable and regular.
# Reject symbolic links so policy changes cannot follow an unexpected target.
# The first argument identifies the rule in any error message.
verify_config_files() {
    local rule_id="$1" file
    shift
    for file in "$@"; do
        if [[ ! -f "$file" || ! -r "$file" || -L "$file" ]]; then
            log "ERROR [$rule_id] Unable to access $file"
            return 1
        fi
    done
    return 0
}

# Create a unique backup beside the original configuration file.
# Preserve its permissions and print the backup path for the caller.
# Remove an incomplete backup if copying fails.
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

# Prepare a replacement file from a backup without installing it.
# Put the new policy first, then append lines that do not match the rule pattern.
# Preserve file metadata and print the temporary path for the caller.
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

# Replace one persistent configuration while keeping a recovery copy.
# Verify the installed content against the prepared file and restore the
# backup if the verification fails. Log each important outcome by rule ID.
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
    # Read the prepared file before installation for content comparison.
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
    # Restore the original file if the installed content differs.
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

# ============================================================
# 5. Initialization and preflight checks
# ============================================================

log "Hardening framework initialized"
# Check library files and their syntax before loading any hardening functions.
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

# ============================================================
# 6. Optional account preview
# ============================================================

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != '--list-users' ) ]]; then
    log "ERROR [FRAMEWORK] Unknown argument"
    exit 1
fi
if [[ "${1:-}" == '--list-users' ]]; then
    # Preview account cleanup without running any hardening rule.
    list_cleanup_users
    exit $?
fi

# ============================================================
# 7. Apply every hardening rule
# ============================================================

# Continue with the remaining rules after an individual failure.
STATUS="PASS"

# Record installed packages before hardening.
if ! AUDIT_PACKAGES_BEFORE=$(dpkg-query -W -f='${Package} ${db:Status-Status}\n'); then
    AUDIT_PACKAGES_BEFORE=""
    log "ERROR [AUDIT] Unable to read initial package state"
    STATUS="FAIL"
fi

# Record each failed rule, then continue so the report covers the full run.
for hardening_function in update_system remove_bloatware install_security_tools \
    configure_firewall harden_kernel configure_password_policy configure_lockout \
    harden_ssh cleanup_users lock_root_password; do
    log "INFO [FRAMEWORK] Running $hardening_function"
    if ! "$hardening_function"; then
        log "ERROR [FRAMEWORK] Failed: $hardening_function"
        STATUS="FAIL"
    fi
done

# ============================================================
# 8. Generate the audit report
# ============================================================

# Report the observed results after all hardening functions have run.
if ! generate_audit_report; then
    log "ERROR [AUDIT] Unable to generate audit report"
    STATUS="FAIL"
else
    log "SUCCESS [AUDIT] Audit report saved"
fi

# Report the overall result after all rules have been attempted.
if [[ "$STATUS" == "FAIL" ]]; then
    log "ERROR [FRAMEWORK] Hardening finished with errors"
    echo "Hardening finished with errors. See $LOG_FILE"
    exit 1
fi

log "SUCCESS [FRAMEWORK] Hardening finished; review runtime warnings and live tests"
echo "Hardening finished. See $LOG_FILE"
exit 0
