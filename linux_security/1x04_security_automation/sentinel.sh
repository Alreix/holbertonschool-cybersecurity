#!/bin/bash

config_file="./sentinel.conf"

# Check that the configuration file exists and is readable
if [ ! -f "$config_file" ] || [ ! -r "$config_file" ]; then
    echo "ERROR: Configuration file is missing or unreadable" >&2
    exit 1
fi

# Load the configuration variables
if ! source "$config_file"; then
    echo "ERROR: Failed to load configuration" >&2
    exit 1
fi

# Validate required configuration variables
for required_var in SERVICES FILES_TO_WATCH; do
    if ! declare -p "$required_var" >/dev/null 2>&1; then
        echo "ERROR: $required_var is not defined" >&2
        exit 1
    fi
done

# Monitor and restart configured services
check_services() {
    local svc

    # Iterate through the configured services
    for svc in "${SERVICES[@]}"; do

        # Check whether the service is running
        if pgrep -f "$svc" >/dev/null; then
            echo "OK: $svc is running"
        else
            # Attempt to restart the stopped service
            if eval "$svc"; then
                echo "FIXED: Restarted $svc"
            else
                echo "ERROR: Failed to restart $svc" >&2
            fi
        fi
    done
}

# Verify and restore the integrity of critical files
check_integrity() {
    local file filename golden_file file_hash golden_hash

    # Detect failures within pipelines
    set -o pipefail

    # Iterate through the configured files
    for file in "${FILES_TO_WATCH[@]}"; do

        # Build the golden copy path
        filename=$(basename "$file")
        golden_file="/var/backups/sentinel/${filename}.gold"

        # Calculate the MD5 hashes
        if ! file_hash=$(md5sum "$file" | awk '{print $1}') ||
           ! golden_hash=$(md5sum "$golden_file" | awk '{print $1}'); then
            echo "ERROR: Failed to calculate hashes for $file" >&2
            return 1
        fi

        # Compare the file with its golden copy
        if [ "$file_hash" != "$golden_hash" ]; then

            # Restore the modified file
            if cp "$golden_file" "$file"; then
                echo "FIXED: Restored $file"
            else
                echo "ERROR: Failed to restore $file" >&2
                return 1
            fi
        else
            echo "OK: $file integrity verified"
        fi
    done
}

# Run service health checks
check_services

# Run file integrity checks
check_integrity