# ============================================================================
# TEST FRAMEWORK - AUTHENTICATION
# ============================================================================


function Get-CachedAccessToken
{
  <#
  .SYNOPSIS
    Return the session-cached access token, or $null if no token is cached.
  #>
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'Token is cached for the whole PowerShell session so many test files reuse one Azure CLI call.')]
  [CmdletBinding()]
  param()

  $cachedToken = $global:AzDOCompileTestTokenCache
  if ($null -eq $cachedToken)
  {
    return $null
  }
  $expiresAt = if ($null -ne $cachedToken.expires_on)
  {
    [DateTimeOffset]::FromUnixTimeSeconds([long]$cachedToken.expires_on)
  }
  else
  {
    [DateTimeOffset]::Parse($cachedToken.expiresOn, [System.Globalization.CultureInfo]::InvariantCulture)
  }
  if ($expiresAt -le [DateTimeOffset]::UtcNow.AddMinutes(5))
  {
    $global:AzDOCompileTestTokenCache = $null
    return $null
  }
  return $cachedToken.accessToken
}

function Get-AccessToken
{
  <#
  .SYNOPSIS
    Get access token from Azure CLI logged-in context.
  .DESCRIPTION
    The token is cached in the global scope for the lifetime of the PowerShell
    session, so that running many test files only invokes the (slow) Azure CLI once.
    Token expiry is not checked; an expired token may cause requests to fail.
  #>
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'Token is cached for the whole PowerShell session so many test files reuse one Azure CLI call.')]
  [CmdletBinding()]
  param()

  if (Get-CachedAccessToken)
  {
    Write-Verbose "Using cached access token"
    return Get-CachedAccessToken
  }

  # Azure Pipelines: use the job access token (System.AccessToken must be mapped
  # into the step's environment as SYSTEM_ACCESSTOKEN). No Azure CLI required.
  if ($env:SYSTEM_ACCESSTOKEN)
  {
    Write-Verbose "Using SYSTEM_ACCESSTOKEN from the pipeline environment"
    return $env:SYSTEM_ACCESSTOKEN
  }

  Write-Verbose "Retrieving access token from Azure CLI logged-in context..."
  # Keep stderr so the Azure CLI's own error can be reported if the call fails
  $cliOutput = az account get-access-token --output json 2>&1
  $exitCode = $LASTEXITCODE
  $standardError = @($cliOutput | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] } | ForEach-Object { $_.ToString() })
  $json = @($cliOutput | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] })

  $token = $null
  if ($exitCode -eq 0 -and $json)
  {
    try
    {
      $token = ($json -join "`n") | ConvertFrom-Json -ErrorAction Stop
    }
    catch
    {
      $standardError += "Could not parse the Azure CLI output: $( $_.Exception.Message )"
    }
  }

  if (-not $token.accessToken)
  {
    $details = ($standardError -join ' ').Trim()
    if (-not $details)
    {
      $details = "Azure CLI exited with code $exitCode."
    }
    throw "Unable to get access token from Azure CLI. Ensure you are logged in with 'az login' and have the required permissions. Azure CLI error: $details"
  }

  $global:AzDOCompileTestTokenCache = $token
  return $token.accessToken
}

function Invoke-AutoSignIn
{
  <#
  .SYNOPSIS
    Automatically sign in to Azure.
  #>
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]
    $Organization
  )

  try
  {
    Write-Verbose "Starting automatic sign-in process..."
    Write-Verbose "Organization: $Organization"

    # Check if user is already signed in
    Write-Verbose "Checking current authentication status..."
    $currentUser = az account show --output json 2> $null | ConvertFrom-Json
    if ($null -eq $currentUser)
    {
      Write-Host "  -> Not signed in, attempting signin.." -ForegroundColor Cyan
      Write-Verbose "User not signed in, initiating interactive sign-in..."
      az login --output none
      if ($LASTEXITCODE -ne 0)
      {
        throw "az login failed with exit code $LASTEXITCODE"
      }
      Write-Verbose "Successfully signed in to Azure"
      Write-Host "  [OK] Signed in successfully" -ForegroundColor Green
    }
    else
    {
      Write-Verbose "User already signed in: $( $currentUser.user.name )"
    }

    Write-Verbose "Automatic sign-in completed successfully."
  }
  catch
  {
    $errorMessage = $_.Exception.Message
    Write-Verbose "Automatic sign-in failed: $errorMessage"
    throw $errorMessage
  }
}
