#!/bin/bash

# H-01 - Update repositories and installed packages
update_system() {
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

# H-02 - Remove unwanted packages
remove_bloatware() {
    local package installed_packages
    for package in "${BLOATWARE_PACKAGES[@]}"; do
        if ! installed_packages=$(dpkg-query -W -f='${Package} ${db:Status-Status}\n'); then
            log "ERROR [H-02] Package database query failed"
            return 1
        fi
        if printf '%s\n' "$installed_packages" | grep -Fx "$package installed" > /dev/null; then
            if ! DEBIAN_FRONTEND=noninteractive apt-get remove -y "$package"; then
                log "ERROR [H-02] Removal failed: $package"
                return 1
            fi
            if ! installed_packages=$(dpkg-query -W -f='${Package} ${db:Status-Status}\n'); then
                log "ERROR [H-02] Package database verification failed"
                return 1
            fi
        fi
        if printf '%s\n' "$installed_packages" | grep -Fx "$package installed" > /dev/null; then
            log "ERROR [H-02] Package still installed: $package"
            return 1
        fi
        log "STATE [H-02] Package not installed: $package"
    done
}

# H-03 - Install security tools and the PAM dependency
install_security_tools() {
    local package
    if ! DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confold install "${SECURITY_PACKAGES[@]}" "$PASSWORD_QUALITY_PACKAGE"; then
        log "ERROR [H-03] Package installation failed"
        return 1
    fi
    for package in "${SECURITY_PACKAGES[@]}" "$PASSWORD_QUALITY_PACKAGE"; do
        if ! dpkg -s "$package" 2>/dev/null | grep '^Status: install ok installed$' > /dev/null; then
            log "ERROR [H-03] Package not installed: $package"
            return 1
        fi
        log "STATE [H-03] Installed: $package"
    done
}
