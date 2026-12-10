#!/bin/bash

# N-01 / N-02 - Firewall policy
configure_firewall() {
    local firewall_dir temp_config_file backup_file="" policy line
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
    # Build the whole policy once; never append to an existing policy.
    policy="DEFAULT_INPUT=$DEFAULT_INPUT
DEFAULT_OUTPUT=$DEFAULT_OUTPUT
ALLOW_TCP=$SSH_PORT"
    if [[ "$ALLOW_HTTP" == 1 && "$SSH_PORT" != "$HTTP_PORT" ]]; then
        policy="$policy
ALLOW_TCP=$HTTP_PORT"
    fi
    if [[ "$ALLOW_HTTPS" == 1 && "$SSH_PORT" != "$HTTPS_PORT" && ( "$ALLOW_HTTP" != 1 || "$HTTP_PORT" != "$HTTPS_PORT" ) ]]; then
        policy="$policy
ALLOW_TCP=$HTTPS_PORT"
    fi
    if ! temp_config_file=$(mktemp "${FIREWALL_RULES_FILE}.XXXXXX"); then
        log "ERROR [N-01/N-02] Temporary file creation failed"
        return 1
    fi
    if [[ -n "$backup_file" ]] && ! cp -p "$backup_file" "$temp_config_file"; then
        rm -f "$temp_config_file"
        log "ERROR [N-01/N-02] Temporary file preparation failed"
        return 1
    fi
    if ! printf '%s\n' "$policy" > "$temp_config_file" || ! mv -f "$temp_config_file" "$FIREWALL_RULES_FILE"; then
        rm -f "$temp_config_file"
        log "ERROR [N-01/N-02] Firewall policy installation failed"
        return 1
    fi
    if [[ "$(cat "$FIREWALL_RULES_FILE")" != "$policy" ]]; then
        log "ERROR [N-01/N-02] Firewall policy verification failed"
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
    # Verify persistent settings, then attempt runtime activation.
    for setting in "net.ipv4.ip_forward=$IP_FORWARD" "net.ipv4.icmp_echo_ignore_all=$ICMP_ECHO_IGNORE_ALL"; do
        if ! grep -Fxq "$setting" "$SYSCTL_FILE"; then
            log "ERROR [N-03] Persistent setting missing: $setting"
            return 1
        fi
        log "STATE [N-03] Persistent: $setting"

        # Some lab containers expose a read-only kernel filesystem.
        if ! sysctl -w "$setting"; then
            log "WARN [N-03] Runtime activation unavailable: $setting"
        fi
        if actual=$(sysctl -n "${setting%%=*}"); then
            log "STATE [N-03] Runtime: ${setting%%=*}=$actual"
            if [[ "$actual" != "${setting#*=}" ]]; then
                log "WARN [N-03] Runtime value differs from persistent policy: $setting"
            fi
        else
            log "WARN [N-03] Unable to read runtime value: $setting"
        fi
    done
    log "SUCCESS [N-03] Persistent kernel policy verified"
    return 0
}
