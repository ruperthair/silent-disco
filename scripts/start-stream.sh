#!/bin/bash
# Start the silent disco stream on Raspberry Pi (Linux)
# Requires: sudo apt install icecast2 darkice qrencode

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/lib/common.sh"
load_secrets

echo "=== Silent Disco ==="
echo ""

# Get local IP
LOCAL_IP=$(hostname -I | awk '{print $1}')
STREAM_URL="http://$LOCAL_IP:8000/live.mp3"
PLAYER_URL="http://$LOCAL_IP:8080/"

echo "Local IP: $LOCAL_IP"
echo "Player page: $PLAYER_URL"
echo "Stream URL: $STREAM_URL"
echo ""

# Check USB sound card
echo "Audio capture devices:"
arecord -l 2>/dev/null || echo "WARNING: no capture devices found"
echo ""

# Start Icecast if not already running
if ! pgrep -x icecast2 > /dev/null; then
    echo "Starting Icecast..."
    render_template "$PROJECT_DIR/config/icecast.xml" "$RUN_DIR/icecast.xml" \
        "HOSTNAME=$LOCAL_IP" "ICECAST_SHARE=/usr/share/icecast2" "LOGDIR=$RUN_DIR"
    icecast2 -c "$RUN_DIR/icecast.xml" -b
    sleep 2
    echo "Icecast started."
else
    echo "Icecast already running."
fi
echo ""

# Print QR code
echo "=== STREAM QR CODE ==="
if command -v qrencode &> /dev/null; then
    qrencode -t ANSIUTF8 "$PLAYER_URL"
fi
echo ""
echo "Share this URL with listeners: $PLAYER_URL"
echo ""

# Serve the web player
echo "Starting web player on http://$LOCAL_IP:8080/"
write_web_config "$LOCAL_IP"
python3 -m http.server 8080 --directory "$PROJECT_DIR/web" &
WEB_PID=$!
echo "Web player: http://$LOCAL_IP:8080/"
print_admin_details "$LOCAL_IP"
echo ""

# Cleanup on exit
cleanup() {
    echo ""
    echo "Shutting down..."
    kill $WEB_PID 2>/dev/null || true
    killall darkice 2>/dev/null || true
    echo "Done. (Icecast left running — stop with: sudo systemctl stop icecast2)"
}
trap cleanup EXIT INT TERM

# Start DarkIce
echo "Starting audio stream (Ctrl+C to stop)..."
echo ""
render_template "$PROJECT_DIR/config/darkice.cfg" "$RUN_DIR/darkice.cfg"
darkice -c "$RUN_DIR/darkice.cfg"
