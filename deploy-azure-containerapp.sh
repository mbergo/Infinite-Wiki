#!/bin/bash

# Configuration
RESOURCE_GROUP="infinite-wiki-rg"
LOCATION="eastus"
ACR_NAME="infinitewikiregistry"
IMAGE_NAME="infinite-wiki"
ENVIRONMENT_NAME="infinite-wiki-env"
APP_NAME="infinite-wiki-app"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Starting Azure Container Apps deployment for Infinite Wiki...${NC}"

# Check if logged in to Azure
echo -e "${YELLOW}Checking Azure login...${NC}"
if ! az account show >/dev/null 2>&1; then
    echo -e "${RED}Not logged in to Azure. Please run 'az login' first.${NC}"
    exit 1
fi

# Check for .env.local file
if [ ! -f ".env.local" ]; then
    echo -e "${RED}.env.local file not found!${NC}"
    echo -e "${YELLOW}Please create a .env.local file with:${NC}"
    echo "GEMINI_API_KEY=your_gemini_api_key_here"
    exit 1
fi

# Read the Gemini API key
GEMINI_API_KEY=$(grep GEMINI_API_KEY .env.local | cut -d '=' -f2)
if [ -z "$GEMINI_API_KEY" ]; then
    echo -e "${RED}GEMINI_API_KEY not found in .env.local${NC}"
    exit 1
fi

# Create resource group
echo -e "${YELLOW}Creating resource group: $RESOURCE_GROUP${NC}"
az group create --name $RESOURCE_GROUP --location $LOCATION

# Register required providers
echo -e "${YELLOW}Registering required providers...${NC}"
az provider register --namespace Microsoft.App
az provider register --namespace Microsoft.OperationalInsights
az provider register --namespace Microsoft.ContainerRegistry

# Create Azure Container Registry if it doesn't exist
echo -e "${YELLOW}Creating/Updating Azure Container Registry: $ACR_NAME${NC}"
az acr create --resource-group $RESOURCE_GROUP \
    --name $ACR_NAME \
    --sku Basic \
    --admin-enabled true

# Get ACR credentials
echo -e "${YELLOW}Getting ACR credentials...${NC}"
ACR_LOGIN_SERVER=$(az acr show --name $ACR_NAME --query loginServer --output tsv)
ACR_USERNAME=$(az acr credential show --name $ACR_NAME --query username --output tsv)
ACR_PASSWORD=$(az acr credential show --name $ACR_NAME --query 'passwords[0].value' --output tsv)

# Build Docker image locally
echo -e "${YELLOW}Building Docker image...${NC}"
docker build -t $IMAGE_NAME .

# Tag image for ACR
echo -e "${YELLOW}Tagging image for ACR...${NC}"
docker tag $IMAGE_NAME $ACR_LOGIN_SERVER/$IMAGE_NAME:latest

# Login to ACR
echo -e "${YELLOW}Logging in to ACR...${NC}"
echo $ACR_PASSWORD | docker login $ACR_LOGIN_SERVER --username $ACR_USERNAME --password-stdin

# Push image to ACR
echo -e "${YELLOW}Pushing image to ACR...${NC}"
docker push $ACR_LOGIN_SERVER/$IMAGE_NAME:latest

# Create Container Apps environment if it doesn't exist
echo -e "${YELLOW}Creating Container Apps environment...${NC}"
az containerapp env create \
    --name $ENVIRONMENT_NAME \
    --resource-group $RESOURCE_GROUP \
    --location $LOCATION 2>/dev/null || echo "Environment already exists"

# Deploy or update Container App
echo -e "${YELLOW}Deploying to Azure Container Apps...${NC}"
az containerapp create \
    --name $APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --environment $ENVIRONMENT_NAME \
    --image $ACR_LOGIN_SERVER/$IMAGE_NAME:latest \
    --target-port 80 \
    --ingress external \
    --registry-server $ACR_LOGIN_SERVER \
    --registry-username $ACR_USERNAME \
    --registry-password "$ACR_PASSWORD" \
    --env-vars "GEMINI_API_KEY=$GEMINI_API_KEY" \
    --cpu 0.5 \
    --memory 1.0Gi \
    --min-replicas 1 \
    --max-replicas 3 2>/dev/null || \
az containerapp update \
    --name $APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --image $ACR_LOGIN_SERVER/$IMAGE_NAME:latest \
    --set-env-vars "GEMINI_API_KEY=$GEMINI_API_KEY"

# Get the app URL
echo -e "${YELLOW}Getting application details...${NC}"
APP_URL=$(az containerapp show --resource-group $RESOURCE_GROUP --name $APP_NAME --query properties.configuration.ingress.fqdn --output tsv)

echo -e "${GREEN}Deployment complete!${NC}"
echo -e "${GREEN}Your application is accessible at:${NC}"
echo -e "  URL: ${GREEN}https://$APP_URL${NC}"
echo ""
echo -e "${YELLOW}Container App details:${NC}"
echo -e "  Resource Group: $RESOURCE_GROUP"
echo -e "  Container Registry: $ACR_LOGIN_SERVER"
echo -e "  Environment: $ENVIRONMENT_NAME"
echo -e "  App Name: $APP_NAME"
echo ""
echo -e "${YELLOW}Useful commands:${NC}"
echo -e "  View logs: az containerapp logs show --name $APP_NAME --resource-group $RESOURCE_GROUP"
echo -e "  Scale app: az containerapp update --name $APP_NAME --resource-group $RESOURCE_GROUP --min-replicas 2 --max-replicas 10"
echo -e "  Update app: ./deploy-azure-containerapp.sh"
echo -e "  Delete everything: az group delete --name $RESOURCE_GROUP --yes --no-wait"