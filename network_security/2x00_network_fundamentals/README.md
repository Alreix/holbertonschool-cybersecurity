# Network Fundamentals — IPv4 and Routing Exercises

This module contains twelve short Bash exercises for IPv4 notation, subnet calculations and basic routing inspection. Each script is independent and prints a calculated value or a value from the local network stack. These are learning exercises, not a validated IP address calculator.

## Requirements

Linux with Bash and standard tools. Scripts 1–3 require bc; scripts 10–12 use ip from iproute2; script 13 requires traceroute. Some commands require an active network interface or route. Run only on a system where network inspection is permitted.

## Exercises

| Script | Input | Result |
| --- | --- | --- |
| 1-dec2bin.sh | Decimal number | Binary representation padded to eight digits. |
| 2-bin2dec.sh | Binary number | Decimal representation. |
| 3-ip2bin.sh | Dotted IPv4 address | Four binary octets padded to eight digits each. |
| 4-cidr2mask.sh | CIDR prefix length | Dotted decimal subnet mask. |
| 5-network_id.sh | IPv4 address, subnet mask | Network address from an octet-wise AND. |
| 6-broadcast.sh | IPv4 address, subnet mask | Broadcast address from network bits and inverse mask. |
| 7-host_range.sh | IPv4 address, CIDR prefix | A calculated first–last host range. |
| 10-tunnel_ip.sh | None | IPv4 address found on local tun0, if present. |
| 11-decision.sh | Destination IPv4 address | REMOTE if ip route get output contains via; otherwise LOCAL. |
| 12-gateway.sh | None | Gateway field from the default route. |
| 13-hop_count.sh | Destination host | First field of the final traceroute output line. |

Numbering follows the coursework; scripts 0, 8 and 9 are not present in this directory.

## Examples

From this directory:

~~~bash
bash 1-dec2bin.sh 42
bash 3-ip2bin.sh 192.0.2.10
bash 4-cidr2mask.sh 24
bash 5-network_id.sh 192.0.2.10 255.255.255.0
bash 6-broadcast.sh 192.0.2.10 255.255.255.0
bash 7-host_range.sh 192.0.2.10 24
bash 12-gateway.sh
~~~

The example address is from the documentation range and is not a real host. The scripts do not validate input; provide valid IPv4 octets and CIDR prefixes. Script 7 changes only the last octet when calculating the first and last host, so it can produce incorrect ranges for some prefixes, including /31 and /32. Script 11's LOCAL/REMOTE classification is based on a simple text match and can misclassify route output. Script 13's result depends on traceroute output and may be incomplete when hops do not respond. Do not treat these outputs as an authoritative network assessment.
