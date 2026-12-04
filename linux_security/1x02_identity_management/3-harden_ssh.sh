#!/bin/bash
cp "$1" "$1.bak" || exit 1
sed -i \
    -e 's/PermitRootLogin yes/PermitRootLogin no/' \
    -e 's/PasswordAuthentication yes/PasswordAuthentication no/' \
    -e 's/PubkeyAuthentication no/PubkeyAuthentication yes/' \
    "$1" || exit 1
sshd -t -f "$1" && service ssh reload 
