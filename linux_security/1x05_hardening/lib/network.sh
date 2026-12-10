#!/bin/bash

# N-01 / N-02 - Firewall policy
configure_firewall() {
    local firewall_dir policy

    firewall_dir=$(dirname "$FIREWALL_RULES_FILE")

    if ! mkdir -p "$firewall_dir" ||
       ! chmod 755 "$firewall_dir"; then
        log "ERROR [N-01] Unable to create firewall directory"
        return 1
    fi

    policy="DEFAULT_INPUT=$DEFAULT_INPUT
DEFAULT_OUTPUT=$DEFAULT_OUTPUT
ALLOW_TCP=$SSH_PORT"

    if [[ "$ALLOW_HTTP" == 1 ]]; then
        policy="$policy
ALLOW_TCP=$HTTP_PORT"
    fi

    if [[ "$ALLOW_HTTPS" == 1 ]]; then
        policy="$policy
ALLOW_TCP=$HTTPS_PORT"
    fi

    if ! printf '%s\n' "$policy" > "$FIREWALL_RULES_FILE" ||
       ! chmod 644 "$FIREWALL_RULES_FILE"; then
        log "ERROR [N-01/N-02] Firewall policy creation failed"
        return 1
    fi

    if [[ "$(cat "$FIREWALL_RULES_FILE")" != "$policy" ]]; then
        log "ERROR [N-01/N-02] Firewall policy verification failed"
        return 1
    fi

    log "SUCCESS [N-01/N-02] Firewall policy saved"
}

# N-03 - Persistent kernel settings
harden_kernel() {
    local setting

    if ! write_policy "N-03" "$SYSCTL_FILE" \
        '^[[:space:]]*-?[[:space:]]*net[./]ipv4[./](ip_forward|icmp_echo_ignore_all)[[:space:]]*=' \
        "net.ipv4.ip_forward=$IP_FORWARD
net.ipv4.icmp_echo_ignore_all=$ICMP_ECHO_IGNORE_ALL"; then
        return 1
    fi

    for setting in "net.ipv4.ip_forward=$IP_FORWARD" "net.ipv4.icmp_echo_ignore_all=$ICMP_ECHO_IGNORE_ALL"; do
        if ! grep -Fxq "$setting" "$SYSCTL_FILE"; then
            log "ERROR [N-03] Persistent setting missing: $setting"
            return 1
        fi

        log "STATE [N-03] Persistent: $setting"
    done

    log "SUCCESS [N-03] Persistent kernel policy verified"
    return 0
}