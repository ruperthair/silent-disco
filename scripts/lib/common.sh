# Shared helpers for the start scripts. Source this, don't run it.
#
# Passwords live in config/secrets.env, which is generated on first run,
# readable only by you, and kept out of git. The files in config/ are
# templates: placeholders between @ signs are filled in at startup and the real configs
# are written to run/ (also kept out of git).

PROJECT_DIR="${PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
SECRETS_FILE="$PROJECT_DIR/config/secrets.env"
RUN_DIR="$PROJECT_DIR/run"

random_password() {
    # 24 alphanumeric characters: safe in XML, URLs and sed without escaping.
    LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 24
}

generate_secrets() {
    (
        umask 077
        cat > "$SECRETS_FILE" <<EOS
# Silent Disco passwords, generated $(date '+%Y-%m-%d %H:%M').
# Keep this file private. Regenerate with: scripts/passwords.sh rotate
SOURCE_PASSWORD=$(random_password)
RELAY_PASSWORD=$(random_password)
ADMIN_USER=admin
ADMIN_PASSWORD=$(random_password)
EOS
    )
    echo "Generated new passwords in $SECRETS_FILE"
}

load_secrets() {
    [ -f "$SECRETS_FILE" ] || generate_secrets
    # shellcheck disable=SC1090
    . "$SECRETS_FILE"
    : "${SOURCE_PASSWORD:?missing from $SECRETS_FILE}"
    : "${RELAY_PASSWORD:?missing from $SECRETS_FILE}"
    : "${ADMIN_USER:?missing from $SECRETS_FILE}"
    : "${ADMIN_PASSWORD:?missing from $SECRETS_FILE}"
}

# render_template <template> <output> [KEY=VALUE ...]
# Replaces @KEY@ with VALUE for the passwords plus any extra pairs given.
render_template() {
    local template="$1" output="$2"; shift 2
    local args=(-e "s|@SOURCE_PASSWORD@|$SOURCE_PASSWORD|g"
                -e "s|@RELAY_PASSWORD@|$RELAY_PASSWORD|g"
                -e "s|@ADMIN_USER@|$ADMIN_USER|g"
                -e "s|@ADMIN_PASSWORD@|$ADMIN_PASSWORD|g")
    local pair
    for pair in "$@"; do
        args+=(-e "s|@${pair%%=*}@|${pair#*=}|g")
    done
    mkdir -p "$RUN_DIR"
    chmod 700 "$RUN_DIR"
    (umask 077; sed "${args[@]}" "$template" > "$output")
    if grep -q '@[A-Z_]*@' "$output"; then
        echo "ERROR: unfilled placeholders left in $output:" >&2
        grep -n '@[A-Z_]*@' "$output" >&2
        return 1
    fi
}

print_admin_details() {
    local ip="$1"
    echo "Icecast admin: http://$ip:8000/admin/  (user: $ADMIN_USER)"
    echo "Passwords: $SECRETS_FILE  (or run scripts/passwords.sh show)"
}
