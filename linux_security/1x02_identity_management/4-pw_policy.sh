#!/bin/bash

# Check if the required package is installed
# Install it if it is missing
if ! dpkg -s "$1" 2>/dev/null | grep -q '^Status: install ok installed$'; then
    apt-get install -y "$1" || exit 1
fi

# Back up the original PAM configuration file
cp "$2" "$2.bak" || exit 1

# Check if the PAM password quality module is configured
# Insert the module before pam_unix if it is missing
if ! grep -qE '^[[:blank:]]*password[[:blank:]]+.*pam_pwquality\.so' "$2"; then
    sed -i '/^password.*pam_unix\.so/i password requisite pam_pwquality.so retry=3' "$2" || exit 1
fi

# Enforce a minimum password length of 12 characters
# Require at least 3 different character classes
sed -i '/pam_pwquality\.so/s/$/ minlen=12 minclass=3/' "$2"
