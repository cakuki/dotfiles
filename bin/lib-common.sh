#!/usr/bin/env bash
# Common library functions for dotfiles management

# Extract all variables from config files
extract_variables() {
    local config_dir="$1"
    local files=("$config_dir"/*)
    local vars=()

    for file in "${files[@]}"; do
        [[ -f "$file" ]] || continue
        [[ "$(basename "$file")" == "Makefile" ]] && continue

        # Find ${VAR} patterns
        while IFS= read -r var; do
            vars+=("$var")
        done < <(grep -oE '\$\{[A-Z_][A-Z0-9_]*\}' "$file" 2>/dev/null | sed 's/\${\(.*\)}/\1/' | sort -u)

        # Find $VAR patterns
        while IFS= read -r var; do
            vars+=("$var")
        done < <(grep -oE '\$[A-Z_][A-Z0-9_]*([^A-Z0-9_]|$)' "$file" 2>/dev/null | sed 's/\$\([A-Z_][A-Z0-9_]*\).*/\1/' | sort -u)
    done

    # Return unique sorted list
    printf '%s\n' "${vars[@]}" | sort -u
}

# Load known variables from repository
load_known_vars() {
    local known_vars_file="${1:-config/.known-vars}"
    if [[ -f "$known_vars_file" ]]; then
        grep -v '^#' "$known_vars_file" | grep -v '^[[:space:]]*$' || true
    fi
}

# Load stored variables from a config file
load_stored_vars() {
    local var_file="$1"
    if [[ -f "$var_file" ]]; then
        grep -oE '^[A-Z_][A-Z0-9_]*=' "$var_file" | sed 's/=$//' || true
    fi
}

# Parse vars metadata from frontmatter
# Returns: name<TAB>description<TAB>default (one per line)
# Format: # var: VAR_NAME<TAB>description<TAB>default
parse_vars_metadata() {
    local config_dir="$1"
    local files=("$config_dir"/*)

    for file in "${files[@]}"; do
        [[ -f "$file" ]] || continue
        [[ "$(basename "$file")" == "Makefile" ]] && continue

        local in_frontmatter=0

        while IFS= read -r line; do
            # Check for frontmatter delimiter
            if [[ "$line" =~ ^#[[:space:]]*---[[:space:]]*$ ]]; then
                if [[ $in_frontmatter -eq 0 ]]; then
                    in_frontmatter=1
                    continue
                else
                    # End of frontmatter
                    break
                fi
            fi

            if [[ $in_frontmatter -eq 1 ]]; then
                # Check for var: line
                if [[ "$line" =~ ^#[[:space:]]*var:[[:space:]]*(.+)$ ]]; then
                    local var_line="${BASH_REMATCH[1]}"

                    # Split by tab delimiter
                    IFS=$'\t' read -r var_name var_desc var_default <<< "$var_line"

                    # Trim leading/trailing whitespace
                    var_name=$(echo "$var_name" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
                    var_desc=$(echo "$var_desc" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
                    var_default=$(echo "$var_default" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

                    # Output in tab-delimited format
                    printf '%s\t%s\t%s\n' "$var_name" "$var_desc" "$var_default"
                fi
            fi
        done < "$file"
    done
}
