#!/bin/bash
ip addr show dev tun0 | awk '$1 == "inet" {print $2}' | cut -d'/' -f1 