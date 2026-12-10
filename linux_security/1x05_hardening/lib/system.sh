#!/bin/bash

# ============================================================
# H-01 - Update repositories and installed packages
# ============================================================

# Refresh package indexes and upgrade installed packages.
# Keep existing configuration files during unattended upgrades and stop
# this rule if either package manager operation fails.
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

# Remove configured unwanted packages only when they are installed.
# Query the package database again afterward and report every package that
# remains, even if an earlier removal attempt failed.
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

# Install the requested security packages and password quality dependency.
# Check each package's final installation status and return failure if any
# requested package is still missing.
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
        log "STATE [H-03] Package present: $package"
    done
    return "$failed"
}

# ============================================================
# Audit - Generate the hardening report
# ============================================================

# Summarize the current hardening run in the configured audit report.
# Include logged results, the saved firewall policy, removed users, and
# package changes; mark unverifiable or noncompliant results as failures.
generate_audit_report() {
    local package packages_after current_log removed_users firewall

    # Read the final package state.
    if ! packages_after=$(dpkg-query -W -f='${Package} ${db:Status-Status}\n'); then
        packages_after=""
        log "ERROR [AUDIT] Unable to read final package state"
        STATUS="FAIL"
    fi

    # Read the saved firewall policy.
    if ! firewall=$(cat "$FIREWALL_RULES_FILE"); then
        log "ERROR [AUDIT] Unable to read firewall policy"
        STATUS="FAIL"
    fi

    # Extract the results of the current execution only.
    if ! current_log=$(awk '
        /Hardening framework initialized/ {lines=""}
        {lines=lines $0 "\n"}
        END {printf "%s", lines}
    ' "$LOG_FILE"); then
        return 1
    fi

    # Extract the names of successfully removed users.
    removed_users=$(sed -n \
        's/.*STATE \[I-03\] Local account removed: //p' \
        <<< "$current_log")

    # Generate the audit report in the current directory.
    {
        echo "==============================================="
        echo " HARDENING AUDIT REPORT - $(date '+%Y-%m-%d %H:%M:%S')"
        echo "==============================================="
        echo

        # Report logged hardening results, warnings and errors.
        printf '%s\n' "$current_log" |
            grep -E '\] (STATE|SUCCESS|WARN|ERROR) |\] INFO \[I-0[12]\] ' |
            sed -E \
                -e 's/^\[[^]]+\] (INFO|STATE|SUCCESS) /[INFO] /' \
                -e 's/^\[[^]]+\] WARN /[WARN] /' \
                -e 's/^\[[^]]+\] ERROR /[ERROR] /'

        # Report the actual saved firewall policy.
        echo
        echo "[INFO] Firewall policy: $FIREWALL_RULES_FILE"
        printf '%s\n' "$firewall"

        # Report removed users and their count.
        echo
        if [[ -n "$removed_users" ]]; then
            echo "[INFO] $(wc -l <<< "$removed_users") unauthorized users removed: $(paste -sd ',' <<< "$removed_users")."
        else
            echo "[INFO] 0 unauthorized users removed."
        fi

        # Compare package states from before and after the hardening run.
        # Distinguish new changes from packages already present or absent.
        if [[ -n "$AUDIT_PACKAGES_BEFORE" && -n "$packages_after" ]]; then

            for package in "${SECURITY_PACKAGES[@]}" "$PASSWORD_QUALITY_PACKAGE"; do
                if ! grep -Fxq "$package installed" <<< "$packages_after"; then
                    echo "[ERROR] Required package missing: $package"
                    STATUS="FAIL"
                elif grep -Fxq "$package installed" <<< "$AUDIT_PACKAGES_BEFORE"; then
                    echo "[INFO] Already installed: $package"
                else
                    echo "[INFO] Installed: $package"
                fi
            done

            for package in "${BLOATWARE_PACKAGES[@]}"; do
                if grep -Fxq "$package installed" <<< "$packages_after"; then
                    echo "[ERROR] Unwanted package still installed: $package"
                    STATUS="FAIL"
                elif grep -Fxq "$package installed" <<< "$AUDIT_PACKAGES_BEFORE"; then
                    echo "[INFO] Removed: $package"
                else
                    echo "[INFO] Already absent: $package"
                fi
            done

        else
            echo "[ERROR] Package changes could not be verified."
            STATUS="FAIL"
        fi

        # Write the final status after all report checks have updated it.
        echo
        echo "==============================================="
        echo " COMPLIANCE STATUS: $STATUS"
        echo "==============================================="

    } > "$AUDIT_REPORT"
}