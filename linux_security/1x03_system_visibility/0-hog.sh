#!/bin/bash
ps -eo pid,comm,pcpu --sort=-pcpu --no-headers | awk 'NR==1 {print $1, $2}'
