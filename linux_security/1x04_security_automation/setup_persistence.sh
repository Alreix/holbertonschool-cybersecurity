#!/bin/bash

# Stop the script if a command fails
set -e

# Install the systemd service and timer unit files
cp sentinel.service /etc/systemd/system/
cp sentinel.timer /etc/systemd/system/

# Reload systemd to recognize the new unit files
systemctl daemon-reload

# Enable the timer to start automatically at boot
systemctl enable sentinel.timer

# Start the timer immediately
systemctl start sentinel.timer