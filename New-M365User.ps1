<#
    New-M365User.ps1
    --------------------------------------------------------------------
    Create a new Microsoft 365 (Entra ID) user with PowerShell, then get
    the matching on-prem Active Directory "New-ADUser" command handed to
    you ready to run on a domain controller.

    Great for onboarding a new starter in one go.

    WHAT IT DOES
      1. Connects to Microsoft 365 (Microsoft Graph).
      2. Shows you the details and asks you to confirm BEFORE creating.
      3. Creates the cloud user (optional licence assignment).
      4. Builds the matching New-ADUser command and:
           - prints it on screen, and
           - saves it to a .ps1 file you can copy to a DC and run.

    REQUIREMENTS
      - Microsoft Graph PowerShell SDK:
          Install-Module Microsoft.Graph -Scope CurrentUser
      - An account with permission to create users.
      - For the AD part: run the saved command on a DC (or a PC with RSAT /
        the ActiveDirectory module) that can reach your domain.

    HOW TO RUN (interactive - it will ask you questions)
          powershell -ExecutionPolicy Bypass -File .\New-M365User.ps1

    OR pass details straight in, e.g.
          .\New-M365User.ps1 -FirstName Jane -LastName Doe `
              -UserPrincipalName jane.doe@yourcompany.co.uk `
              -JobTitle "Accounts" -Department "Finance"

    NOTE ON HYBRID SETUPS
      If you sync on-prem AD UP to Microsoft 365 (Entra Connect), you would
      normally create the user in AD first and let it sync. This tool suits
      cloud-first setups, or where you want both created explicitly. Use the
      order that fits your environment - don't create duplicates.

    Part of Simon's free IT tools: https://github.com/Simonsk19-maker
    For authorised administrative use on tenants/domains you manage.
    --------------------------------------------------------------------
#>

[CmdletBinding()]
param(
    [string]$FirstName,
    [string]$LastName,
    [string]$UserPrincipalName,   # e.g. jane.doe@yourcompany.co.uk  (this is the login/email)
    [string]$DisplayName,
    [string]$JobTitle,
    [string]$Department,
    [string]$UsageLocation = 'GB',           # two-letter country code, needed for licences
    [string]$LicenseSkuPartNumber,           # e.g. 'O365_BUSINESS_PREMIUM' (leave blank for none)
    [string]$ADOrganizationalUnit,           # e.g. 'OU=Staff,DC=yourcompany,DC=local'
    [string]$OutputFolder = "$PSScriptRoot"
)

$ErrorActionPreference = 'Stop'

function Ask($prompt, $current) {
    if ([string]::IsNullOrWhiteSpace($current)) { return (Read-Host $prompt) }
    return $current
}

Write-Host ""
Write-Host "  New Microsoft 365 user  ->  plus matching AD command" -ForegroundColor Cyan
Write-Host "  ----------------------------------------------------" -ForegroundColor Cyan

# ---------- Gather details ----------
$FirstName         = Ask "First name" $FirstName
$LastName          = Ask "Last name"  $LastName
$UserPrincipalName = Ask "Login / email (user@domain)" $UserPrincipalName
if ([string]::IsNullOrWhiteSpace($DisplayName)) { $DisplayName = "$FirstName $LastName" }
$JobTitle          = Ask "Job title (optional)"  $JobTitle
$Department        = Ask "Department (optional)" $Department

$MailNickname = ($UserPrincipalName.Split('@')[0])

# A sensible, strong temporary password the user must change at first sign-in.
Add-Type -AssemblyName System.Web
$TempPassword = [System.Web.Security.Membership]::GeneratePassword(14, 3)

Write-Host ""
Write-Host "  Please check these details:" -ForegroundColor Yellow
Write-Host "    Display name : $DisplayName"
Write-Host "    Login/email  : $UserPrincipalName"
Write-Host "    Job title    : $JobTitle"
Write-Host "    Department   : $Department"
Write-Host "    Usage location: $UsageLocation"
Write-Host "    Licence      : $(if($LicenseSkuPartNumber){$LicenseSkuPartNumber}else{'(none)'})"
Write-Host ""
$go = Read-Host "Create this Microsoft 365 user now? (y/n)"
if ($go -notmatch '^(y|yes)$') { Write-Host "  Cancelled - nothing was created." -ForegroundColor DarkYellow; return }

# ---------- Connect to Microsoft 365 ----------
if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.Users)) {
    throw "Microsoft Graph SDK not found. Run:  Install-Module Microsoft.Graph -Scope CurrentUser"
}
Write-Host "  Connecting to Microsoft 365 (a sign-in window may appear)..." -ForegroundColor Gray
Connect-MgGraph -Scopes "User.ReadWrite.All","Organization.Read.All" -NoWelcome

# ---------- Create the cloud user ----------
$passwordProfile = @{
    Password                      = $TempPassword
    ForceChangePasswordNextSignIn = $true
}

$newUser = New-MgUser -DisplayName $DisplayName `
    -UserPrincipalName $UserPrincipalName `
    -MailNickname $MailNickname `
    -GivenName $FirstName `
    -Surname $LastName `
    -JobTitle $JobTitle `
    -Department $Department `
    -AccountEnabled `
    -UsageLocation $UsageLocation `
    -PasswordProfile $passwordProfile

Write-Host ""
Write-Host "  [DONE] Microsoft 365 user created." -ForegroundColor Green
Write-Host "         Login:            $UserPrincipalName"
Write-Host "         Temp password:    $TempPassword   (must be changed at first sign-in)" -ForegroundColor Yellow

# ---------- Optional: assign a licence ----------
if ($LicenseSkuPartNumber) {
    try {
        $sku = Get-MgSubscribedSku | Where-Object SkuPartNumber -eq $LicenseSkuPartNumber
        if ($sku) {
            Set-MgUserLicense -UserId $newUser.Id -AddLicenses @(@{SkuId = $sku.SkuId}) -RemoveLicenses @() | Out-Null
            Write-Host "         Licence assigned: $LicenseSkuPartNumber" -ForegroundColor Green
        } else {
            Write-Host "         Could not find licence '$LicenseSkuPartNumber' in this tenant - skipped." -ForegroundColor DarkYellow
            Write-Host "         Tip: run  Get-MgSubscribedSku | Select SkuPartNumber  to see valid names."
        }
    } catch {
        Write-Host "         Licence step skipped: $($_.Exception.Message)" -ForegroundColor DarkYellow
    }
}

# ---------- Build the matching AD command ----------
$sam = $MailNickname
if ($sam.Length -gt 20) { $sam = $sam.Substring(0,20) }   # AD SamAccountName max 20 chars
$ouLine = if ($ADOrganizationalUnit) { "    -Path '$ADOrganizationalUnit' ``n" } else { "    # -Path 'OU=Staff,DC=yourcompany,DC=local'   # <-- set your OU`n" }

$adCommand = @"
# -----------------------------------------------------------
# Matching Active Directory account for: $DisplayName
# Run this on a Domain Controller (or a PC with the ActiveDirectory module).
# Review the -Path (OU) and password before running.
# -----------------------------------------------------------
Import-Module ActiveDirectory

New-ADUser ``
    -Name '$DisplayName' ``
    -GivenName '$FirstName' ``
    -Surname '$LastName' ``
    -DisplayName '$DisplayName' ``
    -SamAccountName '$sam' ``
    -UserPrincipalName '$UserPrincipalName' ``
    -EmailAddress '$UserPrincipalName' ``
    -Title '$JobTitle' ``
    -Department '$Department' ``
$ouLine    -AccountPassword (Read-Host -AsSecureString 'Enter a password for the AD account') ``
    -ChangePasswordAtLogon `$true ``
    -Enabled `$true

Write-Host "AD account '$sam' created." -ForegroundColor Green
"@

# ---------- Show it + save it ----------
$safeName = ($sam -replace '[^a-zA-Z0-9\.\-_]', '_')
$outFile  = Join-Path $OutputFolder ("New-ADUser_{0}.ps1" -f $safeName)
$adCommand | Set-Content -Path $outFile -Encoding UTF8

Write-Host ""
Write-Host "  ============  MATCHING AD COMMAND  ============" -ForegroundColor Cyan
Write-Host $adCommand
Write-Host "  ===============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Saved to: $outFile" -ForegroundColor Green
Write-Host "  Copy that file to your DC and run it to create the matching AD account." -ForegroundColor Gray
Write-Host ""
