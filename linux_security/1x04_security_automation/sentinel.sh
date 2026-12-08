#!/bin/bash

config_file="./sentinel.conf"

# Check that the configuration file exists and is readable
if [ ! -f "$config_file" ] || [ ! -r "$config_file" ]; then
    echo "Error: configuration file is missing or unreadable" >&2
    exit 1
fi

# Load the configuration variables
if ! source "$config_file"; then
    echo "Error: failed to load configuration" >&2
    exit 1
fi

# Validate required configuration variables
for required_var in SERVICES FILES_TO_WATCH; do
    if ! declare -p "$required_var" >/dev/null 2>&1; then
        echo "Error: $required_var is not defined" >&2
        exit 1
    fi
done
