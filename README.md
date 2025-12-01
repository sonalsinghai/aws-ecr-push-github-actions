# AWS ECR Push with GitHub Actions

A secure, production-ready GitHub Actions pipeline that builds Docker images and pushes them to AWS Elastic Container Registry (ECR). This implementation uses OIDC (OpenID Connect) for secure authentication without storing long-lived AWS credentials.

## Overview

This project demonstrates how to automate CI/CD with GitHub Actions to build, tag, and push Docker images to AWS ECR. The workflow streamlines the build and deployment process directly from your GitHub repository, eliminating the need for separate integration and deployment tools.

### Key Features

- **Secure Authentication**: Uses OIDC instead of long-lived AWS access keys
- **Environment-Based Deployments**: Supports DEV, QA, and production environments
- **Manual Workflow Triggers**: Controlled deployments via `workflow_dispatch`
- **Multi-Stage Docker Builds**: Optimized and secure container images
- **Artifact Management**: Build artifacts are uploaded for review and deployment

## Prerequisites

Before getting started, ensure you have:

1. A GitHub account with Actions enabled
2. An AWS account with appropriate permissions
3. An AWS ECR repository created
4. AWS CLI installed (for setup commands)
5. A Dockerfile in your repository (included in this project)

## Security: Why OIDC?

This implementation uses OIDC (OpenID Connect) for authentication instead of traditional AWS access keys. This approach provides:

- **No long-lived credentials**: No need to store AWS access keys in GitHub secrets
- **Short-lived tokens**: Each workflow run receives a temporary, scoped token
- **Fine-grained permissions**: IAM roles can be scoped to specific repositories and branches
- **Better audit trail**: All actions are tied to specific workflow runs
- **Reduced risk**: No risk of credential leakage or expiration issues

## Setup Instructions

### Step 1: Create OIDC Identity Provider in AWS

1. Navigate to AWS IAM Console → **Identity providers**
2. Click **"Add provider"**
3. Choose **"OpenID Connect"**
4. Enter the following:
   - **Provider URL**: `https://token.actions.githubusercontent.com`
   - **Audience**: `sts.amazonaws.com`
5. Click **"Add provider"**
   ![](media/add-identity-provider.png)

### Step 2: Create IAM Role for GitHub Actions

1. Go to AWS IAM Console → **Roles** → **Create role**
2. Select **"Web identity"**
3. Choose the identity provider from list: `token.actions.githubusercontent.com`
4. Select the audience: `sts.amazonaws.com`
5. Add a condition:
   - **Key**: `token.actions.githubusercontent.com:sub`
   - **Value**: `repo:YOUR_GITHUB_ORG/YOUR_REPO:*` (replace with your GitHub organization and repository)
6. Attach the permissions policy from `IAM_ROLE_PERMISSIONS.json` (update the ECR repository name first)
7. Name the role (e.g., `GitHubActions-ECR-Role`)
8. **Note the Role ARN** - you'll need this for GitHub secrets

### Step 3: Update IAM Role Permissions

Update `IAM_ROLE_PERMISSIONS.json` with your actual ECR repository name, then attach it to the IAM role:

```shell
aws iam put-role-policy \
  --role-name GitHubActions-ECR-Role \
  --policy-name ECRPushPolicy \
  --policy-document file://IAM_ROLE_PERMISSIONS.json
```

### Step 4: Configure GitHub Secrets

#### Option A: Environment Secrets (Recommended)

For better security and environment separation:

1. Go to your GitHub repository → **Settings** → **Environments**
2. Create three environments: `DEV`, `QA`, and `main`
3. For each environment, add the following secrets:
   - `AWS_ROLE_ARN`: The ARN of the IAM role created in Step 2
   - `AWS_REGION`: Your AWS region (e.g., `eu-west-2`)
   - `ECR_REPOSITORY`: Your ECR repository name

You can also configure protection rules for each environment:
- Required reviewers for production deployments
- Wait timer before deployment
- Deployment branch restrictions

#### Option B: Repository Secrets

If you prefer repository-level secrets:

1. Go to **Settings** → **Secrets and variables** → **Actions**
2. Add the following secrets:
   - `AWS_ROLE_ARN`: The ARN of the IAM role
   - `AWS_REGION`: Your AWS region
   - `ECR_REPOSITORY`: Your ECR repository name

### Step 5: Workflow File Structure

The workflow file is located at `.github/workflows/ecr-push.yml`. Here's what it does:

#### Workflow Triggers

The workflow uses `workflow_dispatch` for controlled, manual triggering. This allows you to:
- Choose when to deploy
- Select the target environment (DEV, QA, or main)
- Avoid automatic triggers on every commit

**Alternative**: You can use `on: push` to trigger automatically on commits, but this is less controlled.

#### Workflow Steps

1. **Checkout code**: Uses `actions/checkout@v6` to pull code from the repository
2. **Set up JDK 25**: Uses `actions/setup-java@v5` to configure Java 25 and Maven
3. **Build with Maven**: Compiles and packages the Java application
4. **Upload artifacts**: Uses `actions/upload-artifact@v5` to help upload the artifacts when provided with the location to save the WAR file, which can then be downloaded for review and deployment
5. **Configure AWS credentials**: Uses `aws-actions/configure-aws-credentials@v5` with OIDC to authenticate
6. **Login to ECR**: Authenticates with Amazon ECR
7. **Build and push**: Uses `docker/build-push-action@v6` to build, tag, and push the Docker image

The workflow tags images with:
- Commit SHA: `${{ github.sha }}`
- Environment tag: `{environment}-latest`

### Step 6: Test the Workflow

1. Navigate to the **Actions** tab in your GitHub repository
2. Select **"Build and Push to ECR"** workflow
3. Click **"Run workflow"**
4. Choose an environment (DEV, QA, or main)
5. Click **"Run workflow"** to start the deployment

### Step 7: Verify the Docker Image in ECR

1. Go to AWS Console → **ECR** → Your repository
2. Verify that the new image appears with the correct tags
3. Check the image details and metadata

## Security Best Practices

1. **Use Environments**: Separate secrets per environment (DEV, QA, production) for better isolation
2. **Least Privilege**: IAM role should only have permissions needed for ECR push operations
3. **Branch Protection**: Use deployment branch rules in GitHub Environments to restrict which branches can deploy
4. **Required Reviewers**: Add required reviewers for production deployments
5. **Audit Logs**: Monitor CloudTrail for all ECR operations
6. **Image Scanning**: Enable ECR image scanning for vulnerability detection
7. **Pinned Action Versions**: All GitHub Actions use specific versions to prevent unexpected changes
8. **Non-Root Containers**: Docker images run as non-root users for enhanced security

## Additional Resources

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [AWS ECR Documentation](https://docs.aws.amazon.com/ecr/)
- [OIDC with GitHub Actions](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services)
