#!/usr/bin/env bash

set -o pipefail
set -o nounset


FILE_NAME="${0##*/}"
APP_NAME="${FILE_NAME%.sh}"
DATA_DIR="${HOME}/.local/share/${APP_NAME}"
LOG_FILE="${DATA_DIR}/${APP_NAME}.log"


check_root() {
    if [[ "$(id -u)" != 0 ]] then
        echo "$FILE_NAME requires root privileges"
        exit 1
    fi

    return 0
}


check_system() {
    return 0
}


setup_logging() {
    mkdir -p -- "$DATA_DIR"
    touch "$LOG_FILE"

    if [[ ! -w "$LOG_FILE" ]]; then
        echo "$LOG_FILE write access denied"
        exit 1 
    fi

    echo "[$(date -Iseconds)] alt_build starting" | tee -a "$LOG_FILE"
    
    return 0
}


declare -a SUCCESS_STAGES=()
declare -a FAILED_STAGES=()

run_stage() {
    local stage_name="$1"; shift 1 || true

    local count=0
    local decision
    local rc
    
    echo "run stage $stage_name" | tee -a "$LOG_FILE"

    while (( ++count )); do

        if "$@" >> "$LOG_FILE" 2>&1; then
            local text="stage $stage_name completed successfully. attempts=$count"
            echo "$text" | tee -a "$LOG_FILE"
            SUCCESS_STAGES+=("$stage_name")

            return 0
        fi
        rc=$?

        echo "stage $stage_name failed with code=$rc, attempt=$count"

        PS3="choose variant: "
        select ans in "retry" "skip" "abort"; do
            case $ans in
                "retry" ) break ;;
                "skip"  ) FAILED_STAGES+=("$stage_name"); return $rc ;;
                "abort" ) exit $rc ;;
            esac
        done
    done
}


main() {
    check_root
    check_system
    setup_logging

    exit 0
}

main "$@"
