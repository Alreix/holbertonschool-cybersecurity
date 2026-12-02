#!/bin/bash
while IFS= read -r username
do
    if id "$username" > /dev/null 2>&1
    then
        if usermod -L "$username"
        then
            echo "User $username locked"
        fi
    else
        echo "User $username not found"
    fi
done < "$1"
