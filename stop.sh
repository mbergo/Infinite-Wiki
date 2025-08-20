#!/bin/bash

echo "========================================="
echo "   Infinite Wiki - Stopping Server"
echo "========================================="
echo ""

PID_FILE="/tmp/infinite-wiki.pid"

if [ ! -f "$PID_FILE" ]; then
    echo "⚠️  No server is currently running."
    echo "(PID file not found: $PID_FILE)"
    exit 0
fi

PID=$(cat "$PID_FILE")

if ! ps -p "$PID" > /dev/null 2>&1; then
    echo "⚠️  Server process (PID: $PID) is not running."
    rm "$PID_FILE"
    exit 0
fi

echo "Stopping server (PID: $PID)..."

kill "$PID" 2>/dev/null

COUNTER=0
while ps -p "$PID" > /dev/null 2>&1; do
    sleep 1
    COUNTER=$((COUNTER + 1))
    if [ $COUNTER -ge 10 ]; then
        echo "⚠️  Server did not stop gracefully. Force killing..."
        kill -9 "$PID" 2>/dev/null
        break
    fi
done

rm -f "$PID_FILE"

echo "✅ Server stopped successfully."
echo ""