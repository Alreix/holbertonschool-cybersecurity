#!/bin/bash
awk -F: '$3 >= 1000 {print $1}' "$1" | while read -r name; do
    groupname=$(id -Gn "$name")
    for group in $groupname; do
        if [[ "$group" == "disk" || "$group" == "docker" || "$group" == "shadow" ]]; then
            echo "$name:$group"
        fi
    done
done
