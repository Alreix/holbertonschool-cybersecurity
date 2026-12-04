#!/bin/bash
awk -F: '$3 >= 1000 {print $1}' "$1" | while read -r name; do
    for group in $(id -Gn "$name"); do
        if echo "$group" | grep -Eq '^(disk|docker|shadow)$'; then
            echo "$name:$group"
        fi
    done
done
