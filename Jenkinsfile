// Multi-Cloud CI/CD Pipeline for AWS and Azure
// This pipeline deploys applications to multiple cloud environments

pipeline {
    agent any

    parameters {
        choice(
            name: 'CLOUD_PROVIDER',
            choices: ['aws', 'azure', 'both'],
            description: 'Select target cloud provider(s)'
        )
        choice(
            name: 'ENVIRONMENT',
            choices: ['dev', 'staging', 'prod'],
            description: 'Select deployment environment'
        )
        choice(
            name: 'ACTION',
            choices: ['plan', 'apply', 'destroy'],
            description: 'Terraform action to perform'
        )
        string(
            name: 'IMAGE_TAG',
            defaultValue: 'latest',
            description: 'Docker image tag to deploy'
        )
        booleanParam(
            name: 'SKIP_TESTS',
            defaultValue: false,
            description: 'Skip running tests'
        )
        booleanParam(
            name: 'AUTO_APPROVE',
            defaultValue: false,
            description: 'Auto-approve Terraform apply (use with caution)'
        )
    }

    environment {
        PROJECT_NAME = 'multicloud-app'
        DOCKER_REGISTRY_AWS = credentials('aws-ecr-registry')
        DOCKER_REGISTRY_AZURE = credentials('azure-acr-registry')
        AWS_CREDENTIALS = credentials('aws-credentials')
        AZURE_CREDENTIALS = credentials('azure-service-principal')
        TERRAFORM_VERSION = '1.6.0'
    }

    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timestamps()
        timeout(time: 60, unit: 'MINUTES')
        disableConcurrentBuilds()
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.GIT_COMMIT_SHORT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    env.BUILD_TAG = "${params.IMAGE_TAG}-${env.GIT_COMMIT_SHORT}"
                }
            }
        }

        stage('Setup Tools') {
            steps {
                script {
                    // Install/verify Terraform
                    sh '''
                        if ! command -v terraform &> /dev/null; then
                            echo "Installing Terraform..."
                            wget -q https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip
                            unzip -o terraform_${TERRAFORM_VERSION}_linux_amd64.zip
                            sudo mv terraform /usr/local/bin/
                        fi
                        terraform --version
                    '''
                }
            }
        }

        stage('Code Quality & Tests') {
            when {
                expression { !params.SKIP_TESTS }
            }
            parallel {
                stage('Lint') {
                    steps {
                        sh '''
                            echo "Running linters..."
                            # Add your linting commands here
                            # npm run lint
                            # pylint src/
                        '''
                    }
                }
                stage('Unit Tests') {
                    steps {
                        sh '''
                            echo "Running unit tests..."
                            # Add your test commands here
                            # npm test
                            # pytest tests/
                        '''
                    }
                }
                stage('Security Scan') {
                    steps {
                        sh '''
                            echo "Running security scans..."
                            # trivy fs --severity HIGH,CRITICAL .
                            # npm audit
                        '''
                    }
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    sh '''
                        echo "Building Docker image..."
                        docker build -t ${PROJECT_NAME}:${BUILD_TAG} \
                            --build-arg BUILD_NUMBER=${BUILD_NUMBER} \
                            --build-arg GIT_COMMIT=${GIT_COMMIT_SHORT} \
                            -f docker/Dockerfile .
                    '''
                }
            }
        }

        stage('Push to AWS ECR') {
            when {
                expression { params.CLOUD_PROVIDER == 'aws' || params.CLOUD_PROVIDER == 'both' }
            }
            steps {
                script {
                    withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', 
                                     credentialsId: 'aws-credentials',
                                     accessKeyVariable: 'AWS_ACCESS_KEY_ID',
                                     secretKeyVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                        sh '''
                            echo "Pushing to AWS ECR..."
                            aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin ${DOCKER_REGISTRY_AWS}
                            
                            docker tag ${PROJECT_NAME}:${BUILD_TAG} ${DOCKER_REGISTRY_AWS}/${PROJECT_NAME}:${BUILD_TAG}
                            docker tag ${PROJECT_NAME}:${BUILD_TAG} ${DOCKER_REGISTRY_AWS}/${PROJECT_NAME}:latest
                            
                            docker push ${DOCKER_REGISTRY_AWS}/${PROJECT_NAME}:${BUILD_TAG}
                            docker push ${DOCKER_REGISTRY_AWS}/${PROJECT_NAME}:latest
                        '''
                    }
                }
            }
        }

        stage('Push to Azure ACR') {
            when {
                expression { params.CLOUD_PROVIDER == 'azure' || params.CLOUD_PROVIDER == 'both' }
            }
            steps {
                script {
                    withCredentials([usernamePassword(credentialsId: 'azure-acr-credentials',
                                                      usernameVariable: 'ACR_USERNAME',
                                                      passwordVariable: 'ACR_PASSWORD')]) {
                        sh '''
                            echo "Pushing to Azure ACR..."
                            docker login ${DOCKER_REGISTRY_AZURE} -u ${ACR_USERNAME} -p ${ACR_PASSWORD}
                            
                            docker tag ${PROJECT_NAME}:${BUILD_TAG} ${DOCKER_REGISTRY_AZURE}/${PROJECT_NAME}:${BUILD_TAG}
                            docker tag ${PROJECT_NAME}:${BUILD_TAG} ${DOCKER_REGISTRY_AZURE}/${PROJECT_NAME}:latest
                            
                            docker push ${DOCKER_REGISTRY_AZURE}/${PROJECT_NAME}:${BUILD_TAG}
                            docker push ${DOCKER_REGISTRY_AZURE}/${PROJECT_NAME}:latest
                        '''
                    }
                }
            }
        }

        stage('Terraform Init & Validate') {
            parallel {
                stage('AWS Init') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'aws' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/aws/${params.ENVIRONMENT}") {
                            withCredentials([[$class: 'AmazonWebServicesCredentialsBinding',
                                             credentialsId: 'aws-credentials',
                                             accessKeyVariable: 'AWS_ACCESS_KEY_ID',
                                             secretKeyVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                                sh '''
                                    terraform init -input=false
                                    terraform validate
                                    terraform fmt -check -recursive
                                '''
                            }
                        }
                    }
                }
                stage('Azure Init') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'azure' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/azure/${params.ENVIRONMENT}") {
                            withCredentials([azureServicePrincipal(credentialsId: 'azure-service-principal',
                                                                   subscriptionIdVariable: 'ARM_SUBSCRIPTION_ID',
                                                                   clientIdVariable: 'ARM_CLIENT_ID',
                                                                   clientSecretVariable: 'ARM_CLIENT_SECRET',
                                                                   tenantIdVariable: 'ARM_TENANT_ID')]) {
                                sh '''
                                    terraform init -input=false
                                    terraform validate
                                    terraform fmt -check -recursive
                                '''
                            }
                        }
                    }
                }
            }
        }

        stage('Terraform Plan') {
            parallel {
                stage('AWS Plan') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'aws' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/aws/${params.ENVIRONMENT}") {
                            withCredentials([[$class: 'AmazonWebServicesCredentialsBinding',
                                             credentialsId: 'aws-credentials',
                                             accessKeyVariable: 'AWS_ACCESS_KEY_ID',
                                             secretKeyVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                                sh """
                                    terraform plan \
                                        -var="image_tag=${BUILD_TAG}" \
                                        -var="environment=${params.ENVIRONMENT}" \
                                        -out=tfplan-aws \
                                        -input=false
                                """
                                stash includes: 'tfplan-aws', name: 'aws-plan'
                            }
                        }
                    }
                }
                stage('Azure Plan') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'azure' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/azure/${params.ENVIRONMENT}") {
                            withCredentials([azureServicePrincipal(credentialsId: 'azure-service-principal',
                                                                   subscriptionIdVariable: 'ARM_SUBSCRIPTION_ID',
                                                                   clientIdVariable: 'ARM_CLIENT_ID',
                                                                   clientSecretVariable: 'ARM_CLIENT_SECRET',
                                                                   tenantIdVariable: 'ARM_TENANT_ID')]) {
                                sh """
                                    terraform plan \
                                        -var="image_tag=${BUILD_TAG}" \
                                        -var="environment=${params.ENVIRONMENT}" \
                                        -out=tfplan-azure \
                                        -input=false
                                """
                                stash includes: 'tfplan-azure', name: 'azure-plan'
                            }
                        }
                    }
                }
            }
        }

        stage('Manual Approval') {
            when {
                allOf {
                    expression { params.ACTION == 'apply' || params.ACTION == 'destroy' }
                    expression { !params.AUTO_APPROVE }
                    expression { params.ENVIRONMENT == 'prod' || params.ENVIRONMENT == 'staging' }
                }
            }
            steps {
                script {
                    def approvalMessage = params.ACTION == 'destroy' 
                        ? "WARNING: You are about to DESTROY resources in ${params.ENVIRONMENT}!"
                        : "Approve deployment to ${params.ENVIRONMENT}?"
                    
                    timeout(time: 30, unit: 'MINUTES') {
                        input message: approvalMessage,
                              ok: 'Proceed',
                              submitter: 'admin,devops-team'
                    }
                }
            }
        }

        stage('Terraform Apply') {
            when {
                expression { params.ACTION == 'apply' }
            }
            parallel {
                stage('AWS Apply') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'aws' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/aws/${params.ENVIRONMENT}") {
                            unstash 'aws-plan'
                            withCredentials([[$class: 'AmazonWebServicesCredentialsBinding',
                                             credentialsId: 'aws-credentials',
                                             accessKeyVariable: 'AWS_ACCESS_KEY_ID',
                                             secretKeyVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                                sh 'terraform apply -input=false -auto-approve tfplan-aws'
                                
                                script {
                                    env.AWS_APP_URL = sh(script: 'terraform output -raw app_url', returnStdout: true).trim()
                                }
                            }
                        }
                    }
                }
                stage('Azure Apply') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'azure' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/azure/${params.ENVIRONMENT}") {
                            unstash 'azure-plan'
                            withCredentials([azureServicePrincipal(credentialsId: 'azure-service-principal',
                                                                   subscriptionIdVariable: 'ARM_SUBSCRIPTION_ID',
                                                                   clientIdVariable: 'ARM_CLIENT_ID',
                                                                   clientSecretVariable: 'ARM_CLIENT_SECRET',
                                                                   tenantIdVariable: 'ARM_TENANT_ID')]) {
                                sh 'terraform apply -input=false -auto-approve tfplan-azure'
                                
                                script {
                                    env.AZURE_APP_URL = sh(script: 'terraform output -raw app_url', returnStdout: true).trim()
                                }
                            }
                        }
                    }
                }
            }
        }

        stage('Terraform Destroy') {
            when {
                expression { params.ACTION == 'destroy' }
            }
            parallel {
                stage('AWS Destroy') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'aws' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/aws/${params.ENVIRONMENT}") {
                            withCredentials([[$class: 'AmazonWebServicesCredentialsBinding',
                                             credentialsId: 'aws-credentials',
                                             accessKeyVariable: 'AWS_ACCESS_KEY_ID',
                                             secretKeyVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                                sh '''
                                    terraform destroy \
                                        -var="image_tag=${BUILD_TAG}" \
                                        -var="environment=${ENVIRONMENT}" \
                                        -auto-approve
                                '''
                            }
                        }
                    }
                }
                stage('Azure Destroy') {
                    when {
                        expression { params.CLOUD_PROVIDER == 'azure' || params.CLOUD_PROVIDER == 'both' }
                    }
                    steps {
                        dir("terraform/environments/azure/${params.ENVIRONMENT}") {
                            withCredentials([azureServicePrincipal(credentialsId: 'azure-service-principal',
                                                                   subscriptionIdVariable: 'ARM_SUBSCRIPTION_ID',
                                                                   clientIdVariable: 'ARM_CLIENT_ID',
                                                                   clientSecretVariable: 'ARM_CLIENT_SECRET',
                                                                   tenantIdVariable: 'ARM_TENANT_ID')]) {
                                sh '''
                                    terraform destroy \
                                        -var="image_tag=${BUILD_TAG}" \
                                        -var="environment=${ENVIRONMENT}" \
                                        -auto-approve
                                '''
                            }
                        }
                    }
                }
            }
        }

        stage('Health Check') {
            when {
                expression { params.ACTION == 'apply' }
            }
            steps {
                script {
                    def healthCheckScript = '''
                        check_health() {
                            local url=$1
                            local max_attempts=10
                            local attempt=1
                            
                            while [ $attempt -le $max_attempts ]; do
                                echo "Health check attempt $attempt for $url"
                                response=$(curl -s -o /dev/null -w "%{http_code}" "$url/health" || echo "000")
                                
                                if [ "$response" = "200" ]; then
                                    echo "Health check passed for $url"
                                    return 0
                                fi
                                
                                echo "Health check failed (HTTP $response), retrying..."
                                sleep 15
                                attempt=$((attempt + 1))
                            done
                            
                            echo "Health check failed after $max_attempts attempts"
                            return 1
                        }
                    '''
                    
                    if (params.CLOUD_PROVIDER == 'aws' || params.CLOUD_PROVIDER == 'both') {
                        if (env.AWS_APP_URL) {
                            sh "${healthCheckScript}\ncheck_health '${env.AWS_APP_URL}'"
                        }
                    }
                    
                    if (params.CLOUD_PROVIDER == 'azure' || params.CLOUD_PROVIDER == 'both') {
                        if (env.AZURE_APP_URL) {
                            sh "${healthCheckScript}\ncheck_health '${env.AZURE_APP_URL}'"
                        }
                    }
                }
            }
        }

        stage('Integration Tests') {
            when {
                allOf {
                    expression { params.ACTION == 'apply' }
                    expression { !params.SKIP_TESTS }
                }
            }
            steps {
                sh '''
                    echo "Running integration tests..."
                    # Add integration test commands
                    # npm run test:integration
                    # pytest tests/integration/
                '''
            }
        }
    }

    post {
        always {
            cleanWs()
            sh 'docker system prune -f || true'
        }
        success {
            script {
                def message = "Deployment SUCCESSFUL to ${params.ENVIRONMENT}\n"
                if (env.AWS_APP_URL) {
                    message += "AWS: ${env.AWS_APP_URL}\n"
                }
                if (env.AZURE_APP_URL) {
                    message += "Azure: ${env.AZURE_APP_URL}\n"
                }
                echo message
                
                // Uncomment to enable Slack notifications
                // slackSend(channel: '#deployments', color: 'good', message: message)
            }
        }
        failure {
            script {
                def message = "Deployment FAILED to ${params.ENVIRONMENT}\nBuild: ${env.BUILD_URL}"
                echo message
                
                // Uncomment to enable Slack notifications
                // slackSend(channel: '#deployments', color: 'danger', message: message)
            }
        }
    }
}
