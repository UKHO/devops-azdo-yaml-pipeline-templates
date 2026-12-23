#Requires -Version 7.0
<#
.SYNOPSIS
    Runs the complete CI/CD deployment pipeline for the CICD folder.

.DESCRIPTION
    This script performs the following operations:
    1. Authenticates to Azure
    2. Initializes Terraform with backend configuration
    3. Validates the Terraform code and checks its formatting
    4. Plans the Terraform deployment
    5. Asks for confirmation of the plan
    6. Applies the Terraform changes

    The script stops as soon as any az or terraform command fails.

.PARAMETER TenantId
    The Azure tenant ID to authenticate against.

.PARAMETER SubscriptionId
    The Azure Subscription ID to find the backend state file.

.EXAMPLE
    ./run-cicd-deployment.ps1 -TenantId <tenant-guid> -SubscriptionId <subscription-guid>
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory)]
  [guid] $TenantId,

  [Parameter(Mandatory)]
  [guid] $SubscriptionId
)

$ErrorActionPreference = 'Stop'

# Native commands such as az and terraform ignore $ErrorActionPreference, so check their exit code
function Assert-LastExitCode
{
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $Command
  )

  if ($LASTEXITCODE -ne 0)
  {
    throw "'$Command' failed with exit code $LASTEXITCODE."
  }
}

$scriptDir = $PSScriptRoot
Set-Location -Path $scriptDir
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Current Directory: $( Get-Location )" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "CI/CD Deployment Script" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Azure Authentication
Write-Host "[1/6] Authenticating to Azure..." -ForegroundColor Green
Write-Host "Checking for existing Azure token..."
az account get-access-token --resource "https://storage.azure.com/" --output none 2> $null
if ($LASTEXITCODE -ne 0)
{
  Write-Host "No valid token found. Logging in to tenant: $TenantId"
  az login --tenant $TenantId --output none
  Assert-LastExitCode -Command 'az login'
}
else
{
  Write-Host "[OK] Valid token already exists, skipping login" -ForegroundColor Yellow
}

Write-Host "Verifying access token for Azure Storage..."
az account get-access-token --resource "https://storage.azure.com/" --output none
Assert-LastExitCode -Command 'az account get-access-token'

Write-Host "Displaying current account..."
az account show --output table
Assert-LastExitCode -Command 'az account show'

Write-Host "[OK] Azure authentication successful" -ForegroundColor Green
Write-Host ""

# Step 2: Terraform Initialization
Write-Host "[2/6] Initializing Terraform..." -ForegroundColor Green
Write-Host "Running terraform init with backend configuration..."
terraform init -migrate-state `
  -backend-config="key=cicd.tfstate" `
  -backend-config="container_name=tfstate-devops-azdo-yaml-pipeline-templates" `
  -backend-config="storage_account_name=devopschapdevsa" `
  -backend-config="resource_group_name=DevOps Chapter Dev" `
  -backend-config="subscription_id=$SubscriptionId" `
  -backend-config="use_azuread_auth=true"
Assert-LastExitCode -Command 'terraform init'

Write-Host "[OK] Terraform initialization successful" -ForegroundColor Green
Write-Host ""

# Step 3: Validation and Formatting
Write-Host "[3/6] Validating Terraform code and checking its formatting..." -ForegroundColor Green

Write-Host "Running terraform validate..."
terraform validate
Assert-LastExitCode -Command 'terraform validate'

# Check formatting only; rewriting files part-way through a deployment would deploy unreviewed changes
Write-Host "Running terraform fmt -check..."
terraform fmt -check -diff
Assert-LastExitCode -Command "terraform fmt -check (run 'terraform fmt' in cicd/ to fix)"

Write-Host "[OK] Validation and formatting check successful" -ForegroundColor Green
Write-Host ""

# Step 4: Terraform Plan
Write-Host "[4/6] Planning Terraform deployment..." -ForegroundColor Green

# Remove any earlier plan, so a failed plan can never lead to applying a stale one
$planFile = Join-Path -Path $scriptDir -ChildPath 'tfplan'
Remove-Item -LiteralPath $planFile -ErrorAction SilentlyContinue

$varFile = Join-Path -Path $scriptDir -ChildPath 'ukho.tfvars'
Write-Host "Running terraform plan -var-file=`"$varFile`" -out=`"$planFile`""
terraform plan -var-file="$varFile" -out="$planFile"
Assert-LastExitCode -Command 'terraform plan'

Write-Host "[OK] Terraform plan successful" -ForegroundColor Green
Write-Host ""

# Step 5: Confirmation of Plan
Write-Host "[5/6] Confirmation..." -ForegroundColor Green
$confirmation = Read-Host -Prompt "Are you happy with the plan? (yes to continue)"
if ($confirmation -ne "yes")
{
  Write-Host "[ERROR] Deployment cancelled by user." -ForegroundColor Red
  exit 1
}

# Step 6: Terraform Apply
Write-Host "[6/6] Applying Terraform changes..." -ForegroundColor Green
if (-not (Test-Path -LiteralPath $planFile -PathType Leaf))
{
  Write-Host "[ERROR] Terraform plan file '$planFile' not found." -ForegroundColor Red
  Write-Host "    Ensure a plan has been created." -ForegroundColor Red
  exit 1
}

Write-Host "Running terraform apply..."
terraform apply "$planFile"
Assert-LastExitCode -Command 'terraform apply'

Write-Host "[OK] Terraform apply successful" -ForegroundColor Green
Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "[OK] CI/CD Deployment Complete!" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
