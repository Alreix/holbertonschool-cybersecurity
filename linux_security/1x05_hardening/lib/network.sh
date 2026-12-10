#!/bin/bash

# ============================================================
# N-01 / N-02 - Firewall hardening
# ============================================================

# Build a persistent firewall policy from the configured defaults and ports.
# Create its destination directory, save the policy, and compare the saved
# content with the intended rules before reporting success.
configure_firewall() {
    local firewall_dir policy

    # N-01 - Create the firewall configuration directory.
    firewall_dir=$(dirname "$FIREWALL_RULES_FILE")

    if ! mkdir -p "$firewall_dir"; then
        log "ERROR [N-01] Unable to create firewall directory"
        return 1
    fi

    # N-01 - Define the default incoming and outgoing policies.
    policy="DEFAULT_INPUT=$DEFAULT_INPUT
DEFAULT_OUTPUT=$DEFAULT_OUTPUT"

    # N-02 - Allow the configured SSH port.
    policy="$policy
ALLOW_TCP=$SSH_PORT"

    # N-02 - Allow HTTP when enabled.
    if [[ "$ALLOW_HTTP" == 1 ]]; then
        policy="$policy
ALLOW_TCP=$HTTP_PORT"
    fi

    # N-02 - Allow HTTPS when enabled.
    if [[ "$ALLOW_HTTPS" == 1 ]]; then
        policy="$policy
ALLOW_TCP=$HTTPS_PORT"
    fi

    # N-01 / N-02 - Write the persistent firewall policy.
    if ! printf '%s\n' "$policy" > "$FIREWALL_RULES_FILE"; then
        log "ERROR [N-01/N-02] Firewall policy creation failed"
        return 1
    fi

    # Verify the saved firewall policy.
    if [[ "$(cat "$FIREWALL_RULES_FILE")" != "$policy" ]]; then
        log "ERROR [N-01/N-02] Firewall policy verification failed"
        return 1
    fi

    log "SUCCESS [N-01/N-02] Firewall policy saved"
}

# ============================================================
# N-03 - Persistent kernel hardening
# ============================================================

# Store the IPv4 forwarding and ICMP echo settings in the sysctl file.
# Verify both saved lines; applying the values at runtime is a separate step.
harden_kernel() {
    local setting

    # Disable IP forwarding and ignore ICMP echo requests.
    # Save both settings without applying them at runtime.
    if ! write_policy "N-03" "$SYSCTL_FILE" \
        '^[[:space:]]*-?[[:space:]]*net[./]ipv4[./](ip_forward|icmp_echo_ignore_all)[[:space:]]*=' \
        "net.ipv4.ip_forward=$IP_FORWARD
net.ipv4.icmp_echo_ignore_all=$ICMP_ECHO_IGNORE_ALL"; then
        return 1
    fi

    # Verify both persistent kernel settings.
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