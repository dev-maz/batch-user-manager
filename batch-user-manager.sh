#!/bin/env bash

if [[ $EUID -ne 0 ]]; then
    echo "Error: Please run as root using 'sudo'"
    exit 1
fi

log_message() {
    local message="$1"
    echo "$message"
    logger -t BATCH_USER_MANAGEMENT "$message"
}

usage() {
    echo "Usage: $0 <create|delete> <filename>"
    echo "  create:  creates users based on the file"
    echo "  delete:  deletes users based on the file"
    exit 1
}

if [[ "$#" -ne 2 ]]; then
    usage
fi

ACTION=$1
USER_FILE=$2

delete_user() {
    local user=$1
    if id "$user" &>/dev/null; then
        userdel -r "$user" &>/dev/null
        log_message "Removed user and home directory for $user"
    else
        log_message "User '$user' doesn't exist."
    fi
}

create_user() {
    local user=$1
    if id "$user" &>/dev/null; then
        log_message "User '$user' already exists"
    else
        useradd -m "$user"
        echo "$user:${user}123" | chpasswd
        passwd -e "$user" &>/dev/null
        log_message "Created user: $user"
    fi
}

if [[ "$ACTION" == "delete" ]]; then
    echo "WARNING: You are about to delete all users listed in $USER_FILE and their home directories"
    read -p "Are you sure? (y/n): " confirmation
    if [[ ! "$confirmation" =~ ^[Yy]$ ]]; then
        echo "Deletion aborted"
        exit 0
    fi
fi

while IFS= read -r username || [[ -n "$username" ]]; do
    if [[ -z "$username" ]]; then
        continue
    else
        case "$ACTION" in
            create) create_user "$username" ;;
            delete) delete_user "$username" ;;
            *) usage ;;
        esac
    fi
done < "$USER_FILE"