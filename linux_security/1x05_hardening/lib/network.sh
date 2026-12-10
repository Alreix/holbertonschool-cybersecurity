#!/bin/bash

# N-01 / N-02 - Firewall policy
configure_firewall() {
    local firewall_dir temp_config_file backup_file="" line
    if ! firewall_dir=$(dirname "$FIREWALL_RULES_FILE") || ! mkdir -p "$firewall_dir"; then
        log "ERROR [N-01] Unable to create firewall directory"
        return 1
    fi
    if [[ -e "$FIREWALL_RULES_FILE" || -L "$FIREWALL_RULES_FILE" ]]; then
        if ! verify_config_files "N-01/N-02" "$FIREWALL_RULES_FILE" ||
           ! backup_file=$(backup_config_file "$FIREWALL_RULES_FILE"); then
            log "ERROR [N-01/N-02] Firewall backup failed"
            return 1
        fi
        log "INFO [N-01/N-02] Backup saved: $backup_file"
    fi
    if ! temp_config_file=$(mktemp "${FIREWALL_RULES_FILE}.XXXXXX"); then
        log "ERROR [N-01/N-02] Temporary file creation failed"
        return 1
    fi
    if [[ -n "$backup_file" ]]; then
        if ! cp -p "$backup_file" "$temp_config_file"; then
            rm -f "$temp_config_file"
            log "ERROR [N-01/N-02] Temporary file preparation failed"
            return 1
        fi
    fi
    if ! cat > "$temp_config_file" << EOF_POLICY
DEFAULT_INPUT=$DEFAULT_INPUT
DEFAULT_OUTPUT=$DEFAULT_OUTPUT
ALLOW_TCP=$SSH_PORT
EOF_POLICY
    then
        rm -f "$temp_config_file"
        log "ERROR [N-01/N-02] Firewall policy write failed"
        return 1
    fi
    if [[ "$ALLOW_HTTP" == 1 && "$SSH_PORT" != "$HTTP_PORT" ]]; then
        if ! printf 'ALLOW_TCP=%s\n' "$HTTP_PORT" >> "$temp_config_file"; then
            rm -f "$temp_config_file"
            log "ERROR [N-02] HTTP rule write failed"
            return 1
        fi
    fi
    if [[ "$ALLOW_HTTPS" == 1 && "$SSH_PORT" != "$HTTPS_PORT" && ( "$ALLOW_HTTP" != 1 || "$HTTP_PORT" != "$HTTPS_PORT" ) ]]; then
        if ! printf 'ALLOW_TCP=%s\n' "$HTTPS_PORT" >> "$temp_config_file"; then
            rm -f "$temp_config_file"
            log "ERROR [N-02] HTTPS rule write failed"
            return 1
        fi
    fi
    if ! mv -f "$temp_config_file" "$FIREWALL_RULES_FILE"; then
        rm -f "$temp_config_file"
        log "ERROR [N-01/N-02] Firewall policy installation failed"
        return 1
    fi
    while IFS= read -r line; do
        log "STATE [N-01/N-02] $line"
    done < "$FIREWALL_RULES_FILE"
    log "SUCCESS [N-01/N-02] Firewall policy saved (not activated)"
}

# N-03 - Persistent and running kernel settings
harden_kernel() {
    local setting actual
    if ! write_policy "N-03" "$SYSCTL_FILE" \
        '^[[:space:]]*-?[[:space:]]*net[./]ipv4[./](ip_forward|icmp_echo_ignore_all)[[:space:]]*=' \
        "net.ipv4.ip_forward=$IP_FORWARD
net.ipv4.icmp_echo_ignore_all=$ICMP_ECHO_IGNORE_ALL"; then
        return 1
    fi
    if [[ "$APPLY_KERNEL" != 1 ]]; then
        log "WARN [N-03] Persistent settings saved; runtime activation deferred"
        return 0
    fi
    # Apply only the two targeted keys, after saving them persistently.
    for setting in "net.ipv4.ip_forward=$IP_FORWARD" "net.ipv4.icmp_echo_ignore_all=$ICMP_ECHO_IGNORE_ALL"; do
        if ! sysctl -w "$setting" || ! actual=$(sysctl -n "${setting%%=*}"); then
            log "ERROR [N-03] Runtime activation or check failed: $setting"
            return 1
        fi
        if [[ "$actual" != "${setting#*=}" ]]; then
            log "ERROR [N-03] Unexpected runtime value: $setting"
            return 1
        fi
        log "SUCCESS [N-03] Runtime verified: $setting"
    done
}
