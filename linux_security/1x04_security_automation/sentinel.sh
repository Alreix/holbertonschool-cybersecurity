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

# Run service health checks
check_services