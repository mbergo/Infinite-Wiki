#!/bin/bash

set -e

echo "========================================="
echo "   Infinite Wiki - Starting Server"
echo "========================================="
echo ""

if [ ! -d "node_modules" ]; then
    echo "Dependencies not installed. Running setup..."
    ./setup.sh
    echo ""
fi

PID_FILE="/tmp/infinite-wiki.pid"

if [ -f "$PID_FILE" ]; then
    OLD_PID=$(cat "$PID_FILE")
    if ps -p "$OLD_PID" > /dev/null 2>&1; then
        echo "⚠️  Server is already running (PID: $OLD_PID)"
        echo "Use ./stop.sh to stop it first."
        exit 1
    else
        rm "$PID_FILE"
    fi
fi

echo "Starting development server..."
echo ""
npm run dev &
SERVER_PID=$!

echo $SERVER_PID > "$PID_FILE"

echo "✅ Server started with PID: $SERVER_PID"
echo ""
echo "Server is running at: http://localhost:5173"
echo ""
echo "To stop the server, run:"
echo "  ./stop.sh"
echo ""

wait $SERVER_PID