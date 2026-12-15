#!/bin/bash
traceroute -n "$1" | tail -n1 | awk '{print $1}'