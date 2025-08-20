#!/bin/bash

# Infinite Wiki Management Script
# Usage: ./manage.sh [command]

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
APP_NAME="Infinite Wiki"
AZURE_APP_URL="https://infinite-wiki-app.kindwave-c97c295d.eastus.azurecontainerapps.io"
LOCAL_PORT=10000

# Function to display help
show_help() {
    echo -e "${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║            ${GREEN}Infinite Wiki Management Script${BLUE}              ║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${YELLOW}Usage:${NC} ./manage.sh [command]"
    echo ""
    echo -e "${YELLOW}Commands:${NC}"
    echo -e "  ${GREEN}start${NC}        - Start the application on port $LOCAL_PORT (requires build)"
    echo -e "  ${GREEN}stop${NC}         - Stop the local development server"
    echo -e "  ${GREEN}build${NC}        - Build the application for production"
    echo -e "  ${GREEN}rebuild${NC}      - Clean and rebuild the application"
    echo -e "  ${GREEN}run-local${NC}    - Run production build locally"
    echo -e "  ${GREEN}deploy${NC}       - Deploy new version to Azure Container Apps"
    echo -e "  ${GREEN}status${NC}       - Check application status (local and Azure)"
    echo -e "  ${GREEN}logs${NC}         - View Azure Container App logs"
    echo -e "  ${GREEN}clean${NC}        - Clean build artifacts and node_modules"
    echo -e "  ${GREEN}install${NC}      - Install/reinstall dependencies"
    echo -e "  ${GREEN}help${NC}         - Show this help message"
    echo ""
    echo -e "${YELLOW}Azure URL:${NC} $AZURE_APP_URL"
    echo ""
}

# Function to check if port is in use
check_port() {
    if lsof -Pi :$LOCAL_PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Function to start local development
start_app() {
    echo -e "${YELLOW}Starting $APP_NAME on port $LOCAL_PORT...${NC}"
    
    if check_port; then
        echo -e "${RED}Port $LOCAL_PORT is already in use!${NC}"
        echo -e "${YELLOW}Try running: ./manage.sh stop${NC}"
        exit 1
    fi
    
    if [ ! -d "dist" ]; then
        echo -e "${YELLOW}No build found. Building first...${NC}"
        build_app
    fi
    
    echo -e "${GREEN}Starting server on http://localhost:$LOCAL_PORT${NC}"
    npx serve dist -l $LOCAL_PORT
}

# Function to stop local development
stop_app() {
    echo -e "${YELLOW}Stopping local development server...${NC}"
    
    # Find and kill process on port
    if check_port; then
        PID=$(lsof -Pi :$LOCAL_PORT -sTCP:LISTEN -t)
        kill -9 $PID 2>/dev/null
        echo -e "${GREEN}Development server stopped${NC}"
    else
        echo -e "${YELLOW}No server running on port $LOCAL_PORT${NC}"
    fi
    
    # Also kill any node/vite processes
    pkill -f "vite" 2>/dev/null
}

# Function to build the application
build_app() {
    echo -e "${YELLOW}Building $APP_NAME for production...${NC}"
    
    if [ ! -d "node_modules" ]; then
        echo -e "${YELLOW}Dependencies not found. Installing...${NC}"
        npm install
    fi
    
    npm run build
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Build completed successfully!${NC}"
        echo -e "${YELLOW}Build output in: ./dist${NC}"
    else
        echo -e "${RED}Build failed!${NC}"
        exit 1
    fi
}

# Function to rebuild the application
rebuild_app() {
    echo -e "${YELLOW}Rebuilding $APP_NAME...${NC}"
    
    # Clean old build
    echo -e "${YELLOW}Cleaning old build...${NC}"
    rm -rf dist
    
    # Reinstall dependencies
    echo -e "${YELLOW}Reinstalling dependencies...${NC}"
    rm -rf node_modules package-lock.json
    npm install
    
    # Build
    build_app
}

# Function to run production build locally
run_local() {
    echo -e "${YELLOW}Running production build locally...${NC}"
    
    if [ ! -d "dist" ]; then
        echo -e "${YELLOW}No build found. Building...${NC}"
        build_app
    fi
    
    echo -e "${GREEN}Starting preview server on http://localhost:4173${NC}"
    npm run preview
}

# Function to deploy to Azure
deploy_app() {
    echo -e "${YELLOW}Deploying new version to Azure Container Apps...${NC}"
    
    if [ ! -f "deploy-azure-containerapp.sh" ]; then
        echo -e "${RED}Deployment script not found!${NC}"
        exit 1
    fi
    
    # Check for .env.local
    if [ ! -f ".env.local" ]; then
        echo -e "${RED}.env.local file not found!${NC}"
        echo -e "${YELLOW}Please create .env.local with your GEMINI_API_KEY${NC}"
        exit 1
    fi
    
    ./deploy-azure-containerapp.sh
}

# Function to check status
check_status() {
    echo -e "${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║                   Application Status                     ║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    # Check local server
    echo -e "${YELLOW}Local Development Server:${NC}"
    if check_port; then
        echo -e "  ${GREEN}● Running${NC} on http://localhost:$LOCAL_PORT"
    else
        echo -e "  ${RED}○ Not running${NC}"
    fi
    echo ""
    
    # Check Azure deployment
    echo -e "${YELLOW}Azure Container App:${NC}"
    if curl -s -o /dev/null -w "%{http_code}" "$AZURE_APP_URL" | grep -q "200\|301\|302"; then
        echo -e "  ${GREEN}● Live${NC} at $AZURE_APP_URL"
    else
        echo -e "  ${RED}○ Not responding${NC} (may need deployment)"
    fi
    echo ""
    
    # Check build
    echo -e "${YELLOW}Production Build:${NC}"
    if [ -d "dist" ]; then
        BUILD_TIME=$(stat -c %y dist 2>/dev/null || stat -f "%Sm" dist 2>/dev/null)
        echo -e "  ${GREEN}● Available${NC} (built: ${BUILD_TIME:0:19})"
    else
        echo -e "  ${RED}○ Not built${NC}"
    fi
    echo ""
}

# Function to view Azure logs
view_logs() {
    echo -e "${YELLOW}Fetching Azure Container App logs...${NC}"
    
    # Check if logged in to Azure
    if ! az account show >/dev/null 2>&1; then
        echo -e "${RED}Not logged in to Azure. Please run 'az login' first.${NC}"
        exit 1
    fi
    
    az containerapp logs show \
        --name infinite-wiki-app \
        --resource-group infinite-wiki-rg \
        --follow
}

# Function to clean build artifacts
clean_app() {
    echo -e "${YELLOW}Cleaning build artifacts...${NC}"
    
    rm -rf dist
    rm -rf node_modules
    rm -f package-lock.json
    
    echo -e "${GREEN}Cleaned successfully!${NC}"
}

# Function to install dependencies
install_deps() {
    echo -e "${YELLOW}Installing dependencies...${NC}"
    
    if [ -f "package-lock.json" ]; then
        npm ci
    else
        npm install
    fi
    
    echo -e "${GREEN}Dependencies installed!${NC}"
}

# Main script logic
case "$1" in
    start)
        start_app
        ;;
    stop)
        stop_app
        ;;
    build)
        build_app
        ;;
    rebuild)
        rebuild_app
        ;;
    run-local)
        run_local
        ;;
    deploy)
        deploy_app
        ;;
    status)
        check_status
        ;;
    logs)
        view_logs
        ;;
    clean)
        clean_app
        ;;
    install)
        install_deps
        ;;
    help|"")
        show_help
        ;;
    *)
        echo -e "${RED}Unknown command: $1${NC}"
        echo ""
        show_help
        exit 1
        ;;
esac