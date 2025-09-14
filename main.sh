#!/bin/zsh
# shellcheck disable=all

# Filemap CLI: Persistent Loops for the Mindful Developer

# Greeting and Introduction
set -euo pipefail
help() {
    echo "Usage: $0"
    echo ""
    echo "FILEMAP: Persistent Loops for the Mindful Developer"
    echo "---------------------------------------------"
    echo "This script allows you to create or select a blueprint function and apply it to each item in a specified directory or list of files."
    echo ""
    echo "You will be prompted to enter a function if creating a new blueprint, and then to specify a target directory or file containing a list of files."
    echo ""
    echo "Terms:"
    echo ""
    echo "FILO: First In, Last Out"
    echo ""
    echo "Reserved Keywords:"
    echo ""
    echo "\$el(ement)"
    echo "\$element|\$el: The current \`element\` of the array being processed. This is a read-only variable. Elements are processed in FILO order."
    echo ""
    echo "\$i(ndex)"
    echo "\$index|\$i: The (one-based) \`index\` — the cardinal position of \$element in the array."
    echo ""
    echo "\$arr(ay)"
    echo "\$array|\$arr: The entire \`array\` (or \"stack\") of elements. This is a read-only variable."
    echo ""
    echo "Other Variables:"
    echo ""
    echo "\$ENV: Environment variables are the only variables that you can pass into a script outside of the reserved keywords."
    echo ""
    echo "**NOTE**: The script will always exit on error and \$element will always exist. We pre-check these with \`set -euo pipefail\` and \`[[ -e \"\$element\" ]]\`."
    echo ""
    echo "Example:"
    echo "\`\`\`"
    echo "if [[ \"\$MAP_ENV\" == \"production\" ]]; then"
    echo "    zip -r archive.zip \"\$element\" > /dev/null 2>&1"
    echo "    echo -e \"\033c\""
    echo "elif [[ \"\$MAP_ENV\" == \"development\" ]]; then"
    echo "    echo \"[dev]: would run \`zip -r archive.zip \$el\`\""
    echo "fi"
    echo "\`\`\`"
    echo ""
    echo "---------------------------------------------"
    echo ""
    exit 1
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    help
fi



# Blueprint storage directory using XDG cache spec
BLUEPRINT_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/filemap/blueprints"
mkdir -p "$BLUEPRINT_DIR"

# List blueprints
blueprints=("$BLUEPRINT_DIR"/*)
if [[ ${#blueprints[@]} -gt 0 && -e ${blueprints[0]} ]]; then
    echo "Available blueprints:"
    select blueprint in "New Blueprint" "${blueprints[@]##*/}"; do
        if [[ "$REPLY" == "1" ]]; then
            blueprint=""
            break
            elif [[ -n "$blueprint" ]]; then
            break
        fi
    done
else
    echo "No blueprints found. Creating a new one."
    blueprint=""
fi

# If creating new blueprint
if [[ -z "$blueprint" ]]; then
    read -p "Enter your function (e.g., zip -r archive.zip \$element): " user_function
    while [[ -z "$user_function" ]]; do
        echo "Function cannot be empty."
        read -p "Enter your function: " user_function
    done
    read -p "Name this blueprint: " blueprint_name
    blueprint="$BLUEPRINT_DIR/$blueprint_name"
    echo "$user_function" > "$blueprint"
    echo "Blueprint saved as $blueprint_name."
else
    user_function="$(cat "$BLUEPRINT_DIR/$blueprint")"
    echo "Using blueprint: $blueprint"
fi

# Ask for the target directory or file list
read -p "Enter the directory or path to a file with a list of files: " dir_or_file

# Check if the input is a directory or a file

# Initialize variables
set -euo pipefail
element=""
index=0
user_function="$user_function"
array=()
len=0

# __START__
report() {
    echo "$((index + 1))/$len - $element"
    echo "Status: $status"
    echo ""
    echo -e "\033[2m"
    echo "Next---------------------------------------"
    for ((j = index; j < index + 20 && j < len; j++)); do
        echo "  ${array[j]}"
    done
}

status="Processing..."
echo -e "\033[0m"


if [[ -d "$dir_or_file" ]]; then
    echo "Mapping: $dir_or_file"
    tmpfile="$(mktemp)"
    find "$dir_or_file" -mindepth 1 -maxdepth 1 > "$tmpfile"
    dir_or_file="$tmpfile"
fi

if [[ -f "$dir_or_file" ]]; then
    echo "Processing list from file: $dir_or_file"
    mapfile -t array < "$dir_or_file"
    len=${#array[@]}
    for ((index=0; index<len; index++)); do
        element="${array[index]}"
        el="$element"
        i="$index"
        if [[ -e "$element" ]]; then
            report
            (
                trap 'echo "Error occurred during user function execution. Cleaning up..."; [[ -n "$tmpfile" && -f "$tmpfile" ]] && rm -f "$tmpfile"; exit 1' ERR
                eval "$user_function"
            )
            echo -e "\033[2K\r"
            status="OK"
            report
        fi
    done
else
    echo "Invalid input! Please provide a valid directory or file."
    exit 1
fi

