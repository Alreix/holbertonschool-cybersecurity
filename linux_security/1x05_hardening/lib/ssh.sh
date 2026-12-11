#!/bin/bash

# ============================================================
# S-01 / S-02 - SSH authentication and root access
# ============================================================

# Harden global SSH authentication, user access, and root login settings.
# Reject invalid specified users, validate the prepared configuration,
# then install it with backup and reload recovery paths.
harden_ssh() {
    local backup_file temp_config_file ssh_state setting username allowed_state user_uid ssh_policy ssh_pattern
    if ! verify_config_files "S-01/S-02" "$SSHD_CONFIG_FILE"; then
        return 1
    fi
    # Validate each explicitly allowed account before changing SSH configuration.
    for username in "${ALLOWED_SSH_USERS[@]}"; do
        if [[ ! "$username" =~ ^[a-zA-Z_][a-zA-Z0-9_.-]*$ ]]; then
            log "ERROR [S-01] Invalid SSH user name: $username"
            return 1
        fi
        if ! user_uid=$(id -u -- "$username"); then
            log "ERROR [S-01] Unknown SSH user: $username"
            return 1
        fi
        if [[ "$user_uid" == 0 ]]; then
            log "ERROR [S-01] SSH user has UID 0: $username"
            return 1
        fi
    done
    # Back up the current configuration before preparing new directives.
    if ! backup_file=$(backup_config_file "$SSHD_CONFIG_FILE"); then
        log "ERROR [S-01/S-02] SSH backup failed"
        return 1
    fi
    log "INFO [S-01/S-02] Backup saved: $backup_file"
    # Put global directives before Include; retain unrelated lines and optional AllowUsers.
    ssh_policy="Port $SSH_PORT
PasswordAuthentication $SSH_PASSWORD_AUTH
PubkeyAuthentication $SSH_PUBKEY_AUTH
PermitRootLogin $SSH_PERMIT_ROOT_LOGIN
KbdInteractiveAuthentication $SSH_INTERACTIVE_AUTH"
    ssh_pattern='Port|PasswordAuthentication|PubkeyAuthentication|PermitRootLogin|KbdInteractiveAuthentication|ChallengeResponseAuthentication'
    if [[ "${#ALLOWED_SSH_USERS[@]}" -gt 0 ]]; then
        ssh_policy+="
AllowUsers ${ALLOWED_SSH_USERS[*]}"
        ssh_pattern="Port|AllowUsers|${ssh_pattern#Port|}"
    fi
    if ! temp_config_file=$(prepare_policy_file "$SSHD_CONFIG_FILE" "$backup_file" \
        "^[[:space:]]*($ssh_pattern)([[:space:]]|=|$)" "$ssh_policy" I); then
        log "ERROR [S-01/S-02] SSH preparation failed"
        return 1
    fi
    # Check syntax and effective settings before installing the file.
    if ! sshd -t -f "$temp_config_file" || ! ssh_state=$(sshd -T -f "$temp_config_file"); then
        rm -f "$temp_config_file"
        log "ERROR [S-01/S-02] SSH configuration validation failed"
        return 1
    fi
    # Compare effective authentication settings with the requested policy.
    for setting in "passwordauthentication $SSH_PASSWORD_AUTH" "pubkeyauthentication $SSH_PUBKEY_AUTH" \
        "permitrootlogin $SSH_PERMIT_ROOT_LOGIN" "kbdinteractiveauthentication $SSH_INTERACTIVE_AUTH"; do
        if ! printf '%s\n' "$ssh_state" | grep -Fx "$setting" > /dev/null; then
            rm -f "$temp_config_file"
            log "ERROR [S-01/S-02] Effective setting mismatch: $setting"
            return 1
        fi
        log "STATE [SSH] $setting (prepared configuration)"
    done
    # Check the effective port and any explicitly configured allowlist separately.
    if [[ "$(printf '%s\n' "$ssh_state" | grep '^port ')" != "port $SSH_PORT" ]]; then
        rm -f "$temp_config_file"
        log "ERROR [SSH] Effective port mismatch"
        return 1
    fi
    if [[ "${#ALLOWED_SSH_USERS[@]}" -gt 0 ]]; then
        allowed_state=$(printf 'allowusers %s\n' "${ALLOWED_SSH_USERS[@]}")
        if [[ "$(printf '%s\n' "$ssh_state" | grep '^allowusers ')" != "$allowed_state" ]]; then
            rm -f "$temp_config_file"
            log "ERROR [SSH] Effective allowlist mismatch"
            return 1
        fi
    fi

    # Install the validated file and restore the backup if validation fails.
    if ! mv -f "$temp_config_file" "$SSHD_CONFIG_FILE"; then
        rm -f "$temp_config_file"
        log "ERROR [SSH] SSH installation failed"
        return 1
    fi
    if ! sshd -t -f "$SSHD_CONFIG_FILE"; then
        if ! cp -p "$backup_file" "$SSHD_CONFIG_FILE"; then
            log "ERROR [SSH] Rollback failed: $backup_file"
        else
            log "ERROR [SSH] Installed configuration invalid; backup restored"
        fi
        return 1
    fi

    # Reload SSH only when the configuration explicitly enables it.
    if [[ "$RELOAD_SSH" == 1 ]]; then
        if ! service ssh reload; then
            if ! cp -p "$backup_file" "$SSHD_CONFIG_FILE" || ! service ssh reload; then
                log "ERROR [SSH] Rollback or reload failed: $backup_file"
            else
                log "ERROR [SSH] Reload failed; previous configuration restored"
            fi
            return 1
        fi
        log "INFO [SSH] Reload succeeded; new key connection still needs testing"
    else
        log "STATE [SSH] Configuration saved; service not reloaded (lab mode)"
    fi
    log "SUCCESS [S-01/S-02] SSH configuration validated and saved"
    if [[ "${#ALLOWED_SSH_USERS[@]}" -gt 0 ]]; then
        log "STATE [SSH] Configured port: $SSH_PORT; allowed users: ${ALLOWED_SSH_USERS[*]}"
    else
        log "STATE [SSH] Configured port: $SSH_PORT; no new AllowUsers restriction configured"
    fi
}
