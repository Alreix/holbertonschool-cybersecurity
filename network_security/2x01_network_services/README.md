# Network Services — DNS and DHCP Exercises

This module contains twelve short Bash exercises on local network configuration and DNS lookups. Each script answers one focused question; they are learning exercises, not a network scanner or service management tool.

## Topics and tools

- DNS resolution and record types: A, CNAME, MX, TXT, PTR, and SOA.
- Resolver configuration, the local hosts file, direct queries to a chosen DNS server, delegation traces, and zone transfer requests.
- DHCP server identification from NetworkManager's reported lease data.
- Bash pipelines, `dig`, `nmcli`, `grep`, `awk`, and standard GNU utilities.

Run the scripts on a Linux host with Bash. DNS scripts require `dig` (usually from `dnsutils` or `bind-utils`); the DHCP exercise requires NetworkManager and `nmcli`. Network access and DNS server responses affect the results.

## Exercises

| Script | Input | What it prints or requests |
| --- | --- | --- |
| `0-resolver.sh` | None | First `nameserver` address found in `/etc/resolv.conf`. |
| `1-dhcp.sh` | None | First DHCPv4 server identifier reported by `nmcli -f DHCP4 device show`. |
| `2-hosts.sh` | None | IPv4 address on a matching `localhost` line in `/etc/hosts`. |
| `3-address.sh` | Domain | Short A-record answers. |
| `4-cname.sh` | Domain | Short CNAME answers. |
| `5-mx.sh` | Domain | Short MX answers, including priority. |
| `6-txt.sh` | Domain | Short TXT answers. TXT data can contain long or sensitive strings; review before sharing. |
| `7-root.sh` | Domain | Address parsed from the first matching root-server response line in a `dig +trace` result. |
| `8-reverse.sh` | IP address | Short reverse DNS (PTR) answers using `dig -x`. |
| `9-soa.sh` | Domain | First field of the SOA answer, usually the primary name server. |
| `10-direct.sh` | DNS server, domain | Short A-record answers from a specific DNS server (`dig @server`). |
| `11-axfr.sh` | Zone, DNS server | Requests an AXFR zone transfer from the specified server. |

## Examples

From this directory:

```bash
bash 0-resolver.sh
bash 1-dhcp.sh
bash 3-address.sh example.com
bash 8-reverse.sh 8.8.8.8
bash 10-direct.sh 1.1.1.1 example.com
```

Run `11-axfr.sh` only against a DNS zone and server you own or are authorized to test:

```bash
bash 11-axfr.sh example.com ns.example.com
```

## Limitations and care

The scripts are intentionally small and do not validate arguments, normalize results, or handle all platform and DNS response variations. `7-root.sh` depends on the text format of `dig +trace`; `2-hosts.sh` matches a narrow hosts-file layout. A missing result may mean there is no record, a network failure, a different local configuration, or a parser mismatch. An AXFR request is often refused by correctly configured public servers; refusal is not evidence of a fault. Avoid sending internal zone names or private infrastructure details to untrusted resolvers.
