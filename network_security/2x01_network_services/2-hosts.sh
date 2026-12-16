#!/bin/bash
cat /etc/hosts | grep -wE '^([0-9]+\.){3}[0-9]+[[:blank:]]+localhost' | awk '{printf "%s", $1}'