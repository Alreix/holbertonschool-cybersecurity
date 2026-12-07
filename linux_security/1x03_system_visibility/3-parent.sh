#!/bin/bash
ps -p "$1" -o ppid --no-headers | awk '{print $1}'
