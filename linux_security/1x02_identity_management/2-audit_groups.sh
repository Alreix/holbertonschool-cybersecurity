#!/bin/bash
users=$(awk -F: '{if ($3 >= 1000) print $1}' "$1")
for name in $users; do
    groupname=$(id -Gn "$name")
    for group in $groupname; do
        if [[ "$group" == "disk" || "$group" == "docker" || "$group" == "shadow" ]]; then
            echo "$name:$group"
        fi
    done
done
