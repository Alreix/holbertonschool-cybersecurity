#!/bin/bash
nmcli -f DHCP4 device show | grep 'dhcp_server_identifier =' | awk '{print $NF}' | head -n1