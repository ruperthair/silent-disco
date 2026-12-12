#!/bin/bash
# Show or regenerate the Silent Disco passwords.
#   scripts/passwords.sh show     print the current passwords (default)
#   scripts/passwords.sh rotate   make new ones; restart the stream afterwards
set -e
. "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

case "${1:-show}" in
    show)
        load_secrets
        grep -v '^#' "$SECRETS_FILE"
        ;;
    rotate)
        generate_secrets
        echo "Restart the stream for the new passwords to take effect."
        ;;
    *)
        echo "Usage: $0 [show|rotate]" >&2
        exit 1
        ;;
esac
