// Jenkins Job DSL script for setting up the multi-cloud pipeline
// Run this in Jenkins Script Console or use Job DSL plugin

pipelineJob('multi-cloud-deployment') {
    description('Multi-cloud CI/CD pipeline for AWS and Azure deployments')
    
    parameters {
        choiceParam('CLOUD_PROVIDER', ['aws', 'azure', 'both'], 'Target cloud provider(s)')
        choiceParam('ENVIRONMENT', ['dev', 'staging', 'prod'], 'Deployment environment')
        choiceParam('ACTION', ['plan', 'apply', 'destroy'], 'Terraform action')
        stringParam('IMAGE_TAG', 'latest', 'Docker image tag')
        booleanParam('SKIP_TESTS', false, 'Skip running tests')
        booleanParam('AUTO_APPROVE', false, 'Auto-approve Terraform apply')
    }
    
    definition {
        cpsScm {
            scm {
                git {
                    remote {
                        url('https://github.com/your-org/multi-cloud-pipeline.git')
                        credentials('github-credentials')
                    }
                    branch('*/main')
                }
            }
            scriptPath('Jenkinsfile')
        }
    }
    
    triggers {
        githubPush()
    }
    
    properties {
        buildDiscarder {
            strategy {
                logRotator {
                    numToKeepStr('10')
                    artifactNumToKeepStr('5')
                }
            }
        }
        disableConcurrentBuilds()
    }
}

// Credentials setup instructions (run manually)
/*
Required Jenkins Credentials:

1. AWS Credentials (ID: aws-credentials)
   - Type: AWS Credentials
   - Access Key ID: <your-aws-access-key>
   - Secret Access Key: <your-aws-secret-key>

2. Azure Service Principal (ID: azure-service-principal)
   - Type: Azure Service Principal
   - Subscription ID: <subscription-id>
   - Client ID: <client-id>
   - Client Secret: <client-secret>
   - Tenant ID: <tenant-id>

3. AWS ECR Registry (ID: aws-ecr-registry)
   - Type: Secret Text
   - Value: <account-id>.dkr.ecr.<region>.amazonaws.com

4. Azure ACR Registry (ID: azure-acr-registry)
   - Type: Secret Text
   - Value: <registry-name>.azurecr.io

5. Azure ACR Credentials (ID: azure-acr-credentials)
   - Type: Username with password
   - Username: <acr-admin-username>
   - Password: <acr-admin-password>

6. GitHub Credentials (ID: github-credentials)
   - Type: Username with password (or SSH key)
*/
