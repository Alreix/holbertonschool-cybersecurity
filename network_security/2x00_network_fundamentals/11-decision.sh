#!/bin/bash
if ip route get "$1" | grep -wq "via"; then echo "REMOTE"; else echo "LOCAL"; fi