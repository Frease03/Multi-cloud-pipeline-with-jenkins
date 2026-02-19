#!/bin/bash
# Multi-cloud deployment script
# Usage: ./deploy.sh <cloud_provider> <environment> <action>

set -euo pipefail

CLOUD_PROVIDER=${1:-"aws"}
ENVIRONMENT=${2:-"dev"}
ACTION=${3:-"plan"}
IMAGE_TAG=${4:-"latest"}

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

error() {
    log "ERROR: $1" >&2
    exit 1
}

validate_inputs() {
    if [[ ! "$CLOUD_PROVIDER" =~ ^(aws|azure|both)$ ]]; then
        error "Invalid cloud provider. Use: aws, azure, or both"
    fi

    if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
        error "Invalid environment. Use: dev, staging, or prod"
    fi

    if [[ ! "$ACTION" =~ ^(plan|apply|destroy)$ ]]; then
        error "Invalid action. Use: plan, apply, or destroy"
    fi
}

check_aws_credentials() {
    if [[ -z "${AWS_ACCESS_KEY_ID:-}" ]] || [[ -z "${AWS_SECRET_ACCESS_KEY:-}" ]]; then
        error "AWS credentials not set. Export AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY"
    fi
    log "AWS credentials verified"
}

check_azure_credentials() {
    if [[ -z "${ARM_CLIENT_ID:-}" ]] || [[ -z "${ARM_CLIENT_SECRET:-}" ]] || \
       [[ -z "${ARM_SUBSCRIPTION_ID:-}" ]] || [[ -z "${ARM_TENANT_ID:-}" ]]; then
        error "Azure credentials not set. Export ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_SUBSCRIPTION_ID, ARM_TENANT_ID"
    fi
    log "Azure credentials verified"
}

deploy_aws() {
    log "Deploying to AWS - Environment: $ENVIRONMENT, Action: $ACTION"
    
    cd "$PROJECT_ROOT/terraform/environments/aws/$ENVIRONMENT"
    
    terraform init -input=false
    
    case $ACTION in
        plan)
            terraform plan -var="image_tag=$IMAGE_TAG" -var="environment=$ENVIRONMENT" -out=tfplan
            ;;
        apply)
            terraform plan -var="image_tag=$IMAGE_TAG" -var="environment=$ENVIRONMENT" -out=tfplan
            terraform apply -auto-approve tfplan
            log "AWS Deployment complete!"
            terraform output
            ;;
        destroy)
            terraform destroy -var="image_tag=$IMAGE_TAG" -var="environment=$ENVIRONMENT" -auto-approve
            log "AWS Resources destroyed"
            ;;
    esac
}

deploy_azure() {
    log "Deploying to Azure - Environment: $ENVIRONMENT, Action: $ACTION"
    
    cd "$PROJECT_ROOT/terraform/environments/azure/$ENVIRONMENT"
    
    terraform init -input=false
    
    case $ACTION in
        plan)
            terraform plan -var="image_tag=$IMAGE_TAG" -var="environment=$ENVIRONMENT" -out=tfplan
            ;;
        apply)
            terraform plan -var="image_tag=$IMAGE_TAG" -var="environment=$ENVIRONMENT" -out=tfplan
            terraform apply -auto-approve tfplan
            log "Azure Deployment complete!"
            terraform output
            ;;
        destroy)
            terraform destroy -var="image_tag=$IMAGE_TAG" -var="environment=$ENVIRONMENT" -auto-approve
            log "Azure Resources destroyed"
            ;;
    esac
}

main() {
    log "Starting multi-cloud deployment"
    log "Cloud Provider: $CLOUD_PROVIDER"
    log "Environment: $ENVIRONMENT"
    log "Action: $ACTION"
    log "Image Tag: $IMAGE_TAG"
    
    validate_inputs
    
    case $CLOUD_PROVIDER in
        aws)
            check_aws_credentials
            deploy_aws
            ;;
        azure)
            check_azure_credentials
            deploy_azure
            ;;
        both)
            check_aws_credentials
            check_azure_credentials
            deploy_aws
            deploy_azure
            ;;
    esac
    
    log "Deployment script completed successfully"
}

main "$@"
