#!/bin/bash
cat /etc/resolv.conf | grep "^nameserver" | awk '{print $2}' | head -n1