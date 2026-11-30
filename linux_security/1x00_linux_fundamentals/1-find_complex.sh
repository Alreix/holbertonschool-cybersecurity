#!/bin/bash
find "$1" -type f -size +1M ! -name "*.gz" -mtime -1 2>/dev/null 
