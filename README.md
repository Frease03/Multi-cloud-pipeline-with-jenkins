# Multi-Cloud CI/CD Pipeline with Jenkins and Terraform

A production-ready CI/CD pipeline for deploying applications to AWS and Azure using Jenkins and Terraform.

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              Jenkins Pipeline                                │
├─────────────────────────────────────────────────────────────────────────────┤
│  Checkout → Build → Test → Push Image → Terraform Plan → Approve → Apply   │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                    ┌───────────────┴───────────────┐
                    ▼                               ▼
        ┌───────────────────┐           ┌───────────────────┐
        │       AWS         │           │      Azure        │
        ├───────────────────┤           ├───────────────────┤
        │ • VPC & Subnets   │           │ • VNet & Subnets  │
        │ • ECS Fargate     │           │ • Container Apps  │
        │ • ALB             │           │ • ACR             │
        │ • ECR             │           │ • Log Analytics   │
        └───────────────────┘           └───────────────────┘
```

## Structure

```
├── Jenkinsfile                    # Main CI/CD pipeline
├── docker/
│   └── Dockerfile                 # Multi-stage Docker build
├── src/
│   └── index.js                   # Sample application
├── scripts/
│   ├── deploy.sh                  # Manual deployment script
│   └── setup-jenkins.groovy       # Jenkins job configuration
└── terraform/
    ├── modules/
    │   ├── aws/                   # AWS infrastructure module
    │   └── azure/                 # Azure infrastructure module
    └── environments/
        ├── aws/
        │   ├── dev/               # AWS dev environment
        │   └── prod/              # AWS prod environment
        └── azure/
            ├── dev/               # Azure dev environment
            └── prod/              # Azure prod environment
```

## Prerequisites

1. **Jenkins** with plugins: Pipeline, AWS Credentials, Azure Credentials, Docker
2. **Terraform** >= 1.0
3. **Docker** for building images
4. **AWS CLI** and **Azure CLI** (optional for local testing)

## Jenkins Credentials Required

| Credential ID | Type | Description |
|--------------|------|-------------|
| `aws-credentials` | AWS Credentials | AWS Access Key and Secret |
| `azure-service-principal` | Azure Service Principal | Azure SP credentials |
| `aws-ecr-registry` | Secret Text | ECR registry URL |
| `azure-acr-registry` | Secret Text | ACR registry URL |
| `azure-acr-credentials` | Username/Password | ACR admin credentials |

## Usage

### Jenkins Pipeline Parameters

- **CLOUD_PROVIDER**: `aws`, `azure`, or `both`
- **ENVIRONMENT**: `dev`, `staging`, or `prod`
- **ACTION**: `plan`, `apply`, or `destroy`
- **IMAGE_TAG**: Docker image tag (default: `latest`)
- **SKIP_TESTS**: Skip test stages
- **AUTO_APPROVE**: Skip manual approval (use with caution)

### Manual Deployment

```bash
# Deploy to AWS dev
./scripts/deploy.sh aws dev apply

# Deploy to Azure prod
./scripts/deploy.sh azure prod apply

# Deploy to both clouds
./scripts/deploy.sh both dev apply
```

## Configuration

### Backend State Storage

Update the backend configuration in each environment:

**AWS** (`terraform/environments/aws/*/main.tf`):
- S3 bucket for state storage
- DynamoDB table for state locking

**Azure** (`terraform/environments/azure/*/main.tf`):
- Azure Storage Account for state storage

## Security Considerations

- All secrets managed via Jenkins Credentials
- Container images scanned for vulnerabilities
- Non-root container user
- Network security groups restrict traffic
- State files encrypted at rest
CI/CD pipeline with Jenkins and Terraform that can deploy applications to multiple cloud environments 
