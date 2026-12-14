#!/bin/bash

IFS='.' read -ra octets <<< "$1"

binaires=()

for octet in "${octets[@]}"; do
    binaires+=("$(echo "obase=2; $octet" | bc)")
done

printf '%08d.%08d.%08d.%08d\n' "${binaires[@]}"