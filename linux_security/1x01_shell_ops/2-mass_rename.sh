#!/bin/bash
find "$1" -maxdepth 1 -type f -name "*.log" -print0 | xargs -r -0 -I {}  mv -n {} "{}.old"
