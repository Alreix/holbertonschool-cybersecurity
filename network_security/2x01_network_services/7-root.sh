#!/bin/bash
dig "$1" +trace | grep 'Received.*root-servers\.net' | head -n1 | awk '{print $6}' | awk -F'#' '{print $1}'