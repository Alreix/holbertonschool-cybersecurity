#!/bin/bash
awk -F: '{if ($3 < 1000 && ($7 ~/sh$/ || $7 ~/bash$/) && $1 != "root") print $1}' "$1"
