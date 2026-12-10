#!/bin/bash

# ============================================================
# I-01 - Password length, complexity, and expiration
# ============================================================

# Set password quality options in PAM and the default maximum password age.
# Validate the existing PAM stack first, preserve its retry option, then
# verify the saved quality rule and expiration setting.
configure_password_policy() {
    local first_module setting option retry_option=""

    if ! verify_config_files "I-01" "$PAM_PASSWORD_FILE" "$LOGIN_DEFS_FILE"; then
        return 1
    fi
    if ! dpkg -s "$PASSWORD_QUALITY_PACKAGE" 2>/dev/null | grep '^Status: install ok installed$' > /dev/null; then
        log "ERROR [I-01] Password quality package unavailable"
        return 1
    fi
    # The quality module must run before pam_unix uses the password.
    if ! first_module=$(grep -E '^[[:space:]]*password[[:space:]]+' "$PAM_PASSWORD_FILE" | sed -n '1p'); then
        log "ERROR [I-01] Unable to inspect password stack"
        return 1
    fi
    if ! printf '%s\n' "$first_module" | grep -Eq '^[[:space:]]*password[[:space:]]+(requisite|required)[[:space:]]+pam_pwquality\.so([[:space:]]|$)' ||
       ! grep -Eq '^[[:space:]]*password[[:space:]]+.*pam_unix\.so[[:space:]]+.*use_authtok([[:space:]]|$)' "$PAM_PASSWORD_FILE"; then
        log "ERROR [I-01] Password stack requires manual review"
        return 1
    fi
    # Preserve the existing retry option rather than imposing a new policy.
    for option in $first_module; do
        if [[ "$option" == retry=* ]]; then
            retry_option=" $option"
        fi
    done
    # Save the PAM quality rule and default password lifetime.
    if ! write_policy "I-01" "$PAM_PASSWORD_FILE" \
        '^[[:space:]]*password[[:space:]]+.*[[:space:]]pam_pwquality\.so([[:space:]]|$)' \
        "password requisite pam_pwquality.so${retry_option} minlen=$PASS_MIN_LEN ucredit=$PASS_UPPERCASE lcredit=$PASS_LOWERCASE dcredit=$PASS_DIGIT ocredit=$PASS_SPECIAL $PASS_ENFORCE_FOR_ROOT"; then
        return 1
    fi
    if ! write_policy "I-01" "$LOGIN_DEFS_FILE" \
        '^[[:space:]]*PASS_MAX_DAYS([[:space:]]|=|$)' "PASS_MAX_DAYS $PASS_MAX_DAYS"; then
        return 1
    fi
    # Verify both settings after writing them.
    if ! setting=$(grep -E '^[[:space:]]*password[[:space:]]+requisite[[:space:]]+pam_pwquality\.so([[:space:]]|$)' "$PAM_PASSWORD_FILE"); then
        log "ERROR [I-01] Saved PAM policy not found"
        return 1
    fi
    log "STATE [I-01] $setting"
    if ! grep -Fx "PASS_MAX_DAYS $PASS_MAX_DAYS" "$LOGIN_DEFS_FILE" > /dev/null; then
        log "ERROR [I-01] Saved expiration policy not found"
        return 1
    fi
    log "STATE [I-01] Default maximum password age: $PASS_MAX_DAYS days"
    log "INFO [I-01] Password policy saved; test weak password rejection on a test account"
    return 0
}

# ============================================================
# I-02 - Lock accounts after failed password authentication
# ============================================================

# Add pam_faillock to a recognized local authentication stack.
# Preserve supported local options, reject unfamiliar stacks, and save the
# failure threshold before replacing authentication rules.
configure_lockout() {
    local auth_stack original_stack hardened_stack unix_option cap_line=""
    if ! verify_config_files "I-02" "$PAM_AUTH_FILE" "$FAILLOCK_CONFIG_FILE"; then
        return 1
    fi
    if ! dpkg -L "$PAM_MODULES_PACKAGE" 2>/dev/null | grep -E '/pam_faillock\.so$' > /dev/null; then
        log "ERROR [I-02] pam_faillock unavailable"
        return 1
    fi
    # Recognize the standard local Ubuntu stack; do not overwrite custom PAM.
    if ! auth_stack=$(sed -E '/^[[:space:]]*(#|$)/d; s/^[[:space:]]+//; s/[[:space:]]+/ /g; s/ $//' "$PAM_AUTH_FILE"); then
        log "ERROR [I-02] Cannot read PAM authentication stack"
        return 1
    fi
    unix_option=""
    if printf '%s\n' "$auth_stack" | grep -Eq '^auth \[success=1 default=(ignore|bad)\] pam_unix\.so nullok$'; then
        unix_option=' nullok'
    fi
    if printf '%s\n' "$auth_stack" | grep -Fx 'auth optional pam_cap.so' > /dev/null; then
        cap_line=$'\nauth optional pam_cap.so'
    fi
    # Accept only the expected original or previously hardened PAM stack.
    original_stack="auth [success=1 default=ignore] pam_unix.so$unix_option
auth requisite pam_deny.so
auth required pam_permit.so$cap_line"
    hardened_stack="auth required pam_faillock.so preauth silent
auth [success=1 default=bad] pam_unix.so$unix_option
auth [default=die] pam_faillock.so authfail
auth [success=1 default=die] pam_faillock.so authsucc
auth requisite pam_deny.so
auth required pam_permit.so$cap_line"
    if [[ "$auth_stack" != "$original_stack" && "$auth_stack" != "$hardened_stack" ]]; then
        log "ERROR [I-02] Custom PAM stack; manual review required"
        return 1
    fi
    # Save the failure threshold and authentication stack.
    if ! write_policy "I-02" "$FAILLOCK_CONFIG_FILE" '^[[:space:]]*deny[[:space:]]*=' "deny = $FAIL_LOCK_ATTEMPTS"; then
        return 1
    fi
    if ! write_policy "I-02" "$PAM_AUTH_FILE" '^[[:space:]]*auth[[:space:]]+' "$hardened_stack"; then
        return 1
    fi
    if ! grep -Fx "deny = $FAIL_LOCK_ATTEMPTS" "$FAILLOCK_CONFIG_FILE" > /dev/null; then
        log "ERROR [I-02] Saved lockout threshold not found"
        return 1
    fi
    log "STATE [I-02] Configured failed-login threshold: $FAIL_LOCK_ATTEMPTS"
    log "INFO [I-02] Failed-login policy saved; real PAM test required"
}

# ============================================================
# I-03 - Preview and remove unauthorized local accounts
# ============================================================

# Preview regular local accounts eligible for removal.
# Exclude administrators and stop if a candidate provides SSH or sudo access.
# Save the result in cleanup_list for the removal function to use.
list_cleanup_users() {
    local users username user_groups allowed_user
    cleanup_list=""
    if ! users=$(awk -F: -v min="$USER_UID_MIN" -v reserved="$RESERVED_UID" \
        '$3 > min && $3 != reserved {print $1}' "$PASSWD_FILE"); then
        log "ERROR [I-03] Unable to list local accounts"
        return 1
    fi
    for username in $users; do
        if ! user_groups=$(id -nG "$username"); then
            log "ERROR [I-03] Cannot inspect groups: $username"
            return 1
        fi
        if printf '%s\n' "$user_groups" | grep -Eq "(^|[[:space:]])($ADMIN_GROUPS)([[:space:]]|$)"; then
            continue
        fi
        # Stop rather than deleting an account needed for administrative access.
        for allowed_user in "${ALLOWED_SSH_USERS[@]}" "${SUDO_USER:-root}"; do
            if [[ "$username" == "$allowed_user" ]]; then
                log "ERROR [I-03] Cleanup would remove an access account: $username"
                return 1
            fi
        done
        cleanup_list+="$username "
    done
    if [[ -z "$cleanup_list" ]]; then
        log "STATE [I-03] No unauthorized regular local accounts found"
        echo 'I-03: No accounts to remove.'
    else
        log "STATE [I-03] Accounts selected for removal: $cleanup_list"
        printf 'I-03: Accounts selected for removal: %s\n' "$cleanup_list"
    fi
}

# Remove the accounts selected by list_cleanup_users.
# Verify each deletion in the configured account file and continue after failures,
# returning a failure status if any account remains.
cleanup_users() {
    local username remaining_user
    local failed=0
    if ! list_cleanup_users; then
        return 1
    fi
    for username in $cleanup_list; do
        if ! userdel "$username"; then
            log "ERROR [I-03] Account removal failed: $username"
            failed=1
            continue
        fi
        if ! remaining_user=$(awk -F: -v user="$username" '$1 == user {print $1}' "$PASSWD_FILE") || [[ -n "$remaining_user" ]]; then
            log "ERROR [I-03] Local account still present: $username"
            failed=1
            continue
        fi
        log "STATE [I-03] Local account removed: $username"
    done
    if [[ "$failed" == 0 ]]; then
        log "SUCCESS [I-03] Local account cleanup completed"
    fi
    return "$failed"
}

# ============================================================
# I-04 - Lock the root password
# ============================================================

# Lock root password authentication if it is still enabled.
# Read the account status again to confirm that the password is locked.
lock_root_password() {
    local root_status
    if ! root_status=$(LC_ALL=C passwd -S root | awk '{print $2}'); then
        log "ERROR [I-04] Cannot read root password status"
        return 1
    fi
    if [[ "$root_status" != L ]]; then
        if ! passwd -l root; then
            log "ERROR [I-04] Failed to lock root password"
            return 1
        fi
    fi
    if ! root_status=$(LC_ALL=C passwd -S root | awk '{print $2}') || [[ "$root_status" != L ]]; then
        log "ERROR [I-04] Root password lock verification failed"
        return 1
    fi
    log "STATE [I-04] Root password status: L (locked)"
}