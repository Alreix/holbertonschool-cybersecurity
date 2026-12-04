#!/bin/bash

# Create the user account and its home directory
useradd -m -U -s /bin/bash "$1" || exit 1

# Lock the user's password
passwd -l "$1" || exit 1

# Retrieve and validate the user's home directory
home_path=$(getent passwd "$1" | cut -d: -f6)
if [ -z "$home_path" ]; then
    exit 1
fi

# Create the SSH directory with restrictive permissions
mkdir -p "$home_path/.ssh" || exit 1
chmod 700 "$home_path/.ssh" || exit 1

# Store the user's public key in authorized_keys
echo "$2" > "$home_path/.ssh/authorized_keys" || exit 1

# Set the authorized_keys file permissions
chmod 600 "$home_path/.ssh/authorized_keys" || exit 1

# Assign ownership of the SSH directory and its contents
chown -R "$1:$1" "$home_path/.ssh" || exit 1
