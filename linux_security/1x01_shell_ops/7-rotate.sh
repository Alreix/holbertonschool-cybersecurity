#!/bin/bash
mkdir -p "$1/backups" || exit 1

for file in "$1"/*.log
do
    if [ -f "$file" ]
    then
        weight=$(stat -c '%s' "$file")

        if [ "$weight" -gt 1024 ]
        then
            gzip "$file" && mv -n "${file}.gz" "$1/backups/"
        else
            echo "Skipping small file: $(basename "$file")"
        fi
    fi
done
