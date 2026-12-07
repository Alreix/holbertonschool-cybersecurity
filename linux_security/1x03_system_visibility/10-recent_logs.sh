#!/bin/bash
last30=$(date --date="30 minutes ago" +"%H:%M:%S")
awk -v start="$last30" '$3 >= start && /sshd/' "$1"
