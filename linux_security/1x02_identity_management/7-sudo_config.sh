#!/bin/bash

# Validate the username argument
if [ -z "$1" ]; then
    echo "Error: username is required." >&2
    exit 1
fi

# Prevent overwriting an existing sudoers configuration
if [ -e /etc/sudoers.d/junior ]; then
    echo "Error: sudoers configuration already exists." >&2
    exit 1
fi

# Create a temporary sudoers configuration file
temp_file=$(mktemp /etc/sudoers.d/.junior.XXXXXX) || exit 1

# Define the allowed commands with password authentication
echo "$1 ALL=(root) PASSWD: /usr/bin/systemctl restart apache2, /usr/bin/journalctl" > "$temp_file" || exit 1

# Set secure ownership and file permissions
chmod 440 "$temp_file" || exit 1
chown root:root "$temp_file" || exit 1

# Validate the sudoers file syntax
visudo -c -f "$temp_file" || exit 1

# Install the validated sudoers configuration
mv "$temp_file" /etc/sudoers.d/junior || exit 1

# Validate the complete sudoers configuration
visudo -c
