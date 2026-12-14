#!/bin/bash
#!/bin/bash
Nmask=$(( (0xFFFFFFFF << (32 - $1)) & 0xFFFFFFFF )); printf '%d.%d.%d.%d\n' $(( (Nmask >> 24) & 255 )) $(( (Nmask >> 16) & 255 )) $(( (Nmask >> 8) & 255 )) $(( Nmask & 255 ))