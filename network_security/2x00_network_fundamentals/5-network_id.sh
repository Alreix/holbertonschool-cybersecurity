#!/bin/bash
IFS='.' read -ra ip <<< "$1"; IFS='.' read -ra masque <<< "$2"; printf '%d.%d.%d.%d' $((ip[0] & masque[0])) $((ip[1] & masque[1])) $((ip[2] & masque[2])) $((ip[3] & masque[3]))