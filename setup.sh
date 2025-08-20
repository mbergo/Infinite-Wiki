#!/bin/bash

set -e

echo "========================================="
echo "   Infinite Wiki - Setup Script"
echo "========================================="
echo ""

if ! command -v node &> /dev/null; then
    echo "Error: Node.js is not installed."
    echo "Please install Node.js (version 18 or higher) from https://nodejs.org/"
    exit 1
fi

echo "✓ Node.js version: $(node --version)"

if ! command -v npm &> /dev/null; then
    echo "Error: npm is not installed."
    exit 1
fi

echo "✓ npm version: $(npm --version)"
echo ""

echo "Installing dependencies..."
npm install

echo ""
echo "✅ Setup complete!"
echo ""
echo "To start the development server, run:"
echo "  ./start.sh"
echo ""