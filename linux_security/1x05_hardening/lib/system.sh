#!/bin/bash

# ============================================================
# H-01 - Update repositories and installed packages
# ============================================================

update_system() {
    # Refresh package indexes before upgrading installed packages.
    if ! apt-get update; then
        log "ERROR [H-01] Repository update failed"
        return 1
    fi
    log "SUCCESS [H-01] Repository indexes updated"
    if ! DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confold upgrade; then
        log "ERROR [H-01] Package upgrade failed"
        return 1
    fi
    log "SUCCESS [H-01] Package upgrade completed; review remaining upgrades"
}

# ============================================================
# H-02 - Remove unwanted packages
# ============================================================

remove_bloatware() {
    local package installed_packages
    local failed=0
    if ! installed_packages=$(dpkg-query -W -f='${Package} ${db:Status-Status}\n'); then
        log "ERROR [H-02] Package database query failed"
        return 1
    fi
    # Remove only packages currently recorded as installed.
    for package in "${BLOATWARE_PACKAGES[@]}"; do
        if printf '%s\n' "$installed_packages" | grep -Fx "$package installed" > /dev/null; then
            if ! DEBIAN_FRONTEND=noninteractive apt-get remove -y "$package"; then
                log "ERROR [H-02] Removal failed: $package"
                failed=1
            fi
        fi
    done
    # Query the package database again to verify removals.
    if ! installed_packages=$(dpkg-query -W -f='${Package} ${db:Status-Status}\n'); then
        log "ERROR [H-02] Package database verification failed"
        return 1
    fi
    for package in "${BLOATWARE_PACKAGES[@]}"; do
        if printf '%s\n' "$installed_packages" | grep -Fx "$package installed" > /dev/null; then
            log "ERROR [H-02] Package still installed: $package"
            failed=1
        else
            log "STATE [H-02] Package not installed: $package"
        fi
    done
    return "$failed"
}

# ============================================================
# H-03 - Install security tools and the PAM dependency
# ============================================================

install_security_tools() {
    local package
    local failed=0
    if ! DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confold install "${SECURITY_PACKAGES[@]}" "$PASSWORD_QUALITY_PACKAGE"; then
        log "ERROR [H-03] Package installation failed"
        failed=1
    fi
    # Confirm that every requested package is installed.
    for package in "${SECURITY_PACKAGES[@]}" "$PASSWORD_QUALITY_PACKAGE"; do
        if ! dpkg -s "$package" 2>/dev/null | grep '^Status: install ok installed$' > /dev/null; then
            log "ERROR [H-03] Package not installed: $package"
            failed=1
            continue
        fi
        log "STATE [H-03] Installed: $package"
    done
    return "$failed"
}
