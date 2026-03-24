# audit-admins.ps1
# Audit des comptes à privilèges élevés (Domain Admins, Admins locaux, service accounts)
# Point critique en audit ISO 27001 et FINMA : les comptes admin sont la surface d'attaque #1
# Conformité : ISO 27001:2022 A.8.2 | NIST SP 800-53 AC-6, AC-2(6)
# Auteur     : Arnaud MONTCHO — github.com/CrepuSkull
#
# Détections :
#   → Membres Domain Admins / Enterprise Admins
#   → Comptes admin actifs sans activité récente
#   → Comptes admin utilisés au quotidien (absence de compte standard séparé)
#   → Service accounts dans groupes admin
#   → Comptes admin sans MFA enregistré (simulation)

[CmdletBinding()]
param(
    [string]$OutputDir      = "../output",
    [string]$LogDir         = "../logs",
    [string]$AdminGroups    = "GRP_IT_ADMINS,Domain Admins,Enterprise Admins",
    [int]   $InactivityDays = 30,       # Seuil plus bas pour les admins
    [switch]$UseRealAD      = $false
)

$timestamp  = Get-Date -Format "yyyyMMdd_HHmm"
$ReportFile = "$OutputDir/ad_audit_admins_$timestamp.csv"
$LogFile    = "$LogDir/${timestamp}_audit-admins.log"

$null = New-Item -ItemType Directory -Force -Path $OutputDir, $LogDir

function Write-Log {
    param([string]$Level, [string]$Message)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$ts] [$Level] $Message"
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
    $color = switch ($Level) { "INFO"{"Cyan"} "OK"{"Green"} "WARN"{"Yellow"} "HIGH"{"Red"} default{"White"} }
    Write-Host $line -ForegroundColor $color
}

Write-Log "INFO" "=== AUDIT COMPTES À PRIVILÈGES ÉLEVÉS ==="
Write-Log "INFO" "Groupes ciblés : $AdminGroups | Seuil inactivité admin : $InactivityDays jours"

# ─── Jeu de données simulé ─────────────────────────────────────────────────────

$now = Get-Date
$AdminUsers = @(
    # Admin légitime, bien configuré
    [PSCustomObject]@{ SamAccountName="a-mlaurent";   DisplayName="Admin — Michel Laurent";  Enabled=$true;  LastLogonDate=$now.AddDays(-3);  HasStandardAccount=$true;  PasswordNeverExpires=$false; MFARegistered=$true;  Groups="GRP_IT_ADMINS";           EmployeeID="E005"; Notes="" }
    # Admin inactif depuis > 30 jours
    [PSCustomObject]@{ SamAccountName="a-slefebvre";  DisplayName="Admin — Sarah Lefebvre";  Enabled=$true;  LastLogonDate=$now.AddDays(-45); HasStandardAccount=$true;  PasswordNeverExpires=$false; MFARegistered=$true;  Groups="GRP_IT_ADMINS";           EmployeeID="E002"; Notes="Inactif prolongé" }
    # Compte admin utilisé comme compte quotidien (pas de compte standard séparé)
    [PSCustomObject]@{ SamAccountName="ancien.admin"; DisplayName="Ancien Admin SI";         Enabled=$true;  LastLogonDate=$now.AddDays(-2);  HasStandardAccount=$false; PasswordNeverExpires=$true;  MFARegistered=$false; Groups="GRP_IT_ADMINS;GRP_IT_USERS"; EmployeeID="";     Notes="Pas de compte standard séparé — usage quotidien" }
    # Service account dans groupe admin (risque élevé)
    [PSCustomObject]@{ SamAccountName="svc_backup";   DisplayName="Service Backup";          Enabled=$true;  LastLogonDate=$now.AddDays(-1);  HasStandardAccount=$false; PasswordNeverExpires=$true;  MFARegistered=$false; Groups="GRP_IT_ADMINS";           EmployeeID="";     Notes="Service account — justification requise" }
    # Admin sans MFA
    [PSCustomObject]@{ SamAccountName="a-tdurand";    DisplayName="Admin — Thomas Durand";   Enabled=$true;  LastLogonDate=$now.AddDays(-5);  HasStandardAccount=$true;  PasswordNeverExpires=$false; MFARegistered=$false; Groups="GRP_IT_ADMINS";           EmployeeID="E010"; Notes="MFA non enregistré" }
)

Write-Log "INFO" "Comptes admin à analyser : $($AdminUsers.Count)"

# ─── Analyse ───────────────────────────────────────────────────────────────────

$Findings = @()

foreach ($Admin in $AdminUsers) {

    $risks   = @()
    $maxRisk = "OK"
    function Set-Risk { param($r) if ($r -eq "HIGH" -or ($r -eq "MEDIUM" -and $maxRisk -ne "HIGH")) { $script:maxRisk = $r } }

    # Check 1 — Inactivité (seuil plus strict pour les admins)
    if ($Admin.Enabled -and $Admin.LastLogonDate) {
        $days = ($now - $Admin.LastLogonDate).Days
        if ($days -ge $InactivityDays) {
            $risks += "Admin inactif depuis $days jours (seuil : $InactivityDays)"
            Set-Risk "HIGH"
        }
    }

    # Check 2 — Pas de compte standard séparé (SoD)
    if (-not $Admin.HasStandardAccount) {
        $risks += "Absence de compte standard séparé — usage quotidien avec droits admin"
        Set-Risk "HIGH"
    }

    # Check 3 — MFA non enregistré sur compte admin
    if (-not $Admin.MFARegistered) {
        $risks += "MFA non enregistré — compte admin exposé"
        Set-Risk "HIGH"
    }

    # Check 4 — PasswordNeverExpires sur compte admin
    if ($Admin.PasswordNeverExpires) {
        $risks += "PasswordNeverExpires = True sur compte privilégié"
        Set-Risk "HIGH"
    }

    # Check 5 — EmployeeID absent (service account ou compte fantôme)
    if ([string]::IsNullOrWhiteSpace($Admin.EmployeeID)) {
        $risks += "Aucun EmployeeID — service account ou compte non rattaché"
        Set-Risk "MEDIUM"
    }

    $Findings += [PSCustomObject]@{
        SamAccountName      = $Admin.SamAccountName
        DisplayName         = $Admin.DisplayName
        Enabled             = $Admin.Enabled
        LastLogonDate       = $Admin.LastLogonDate.ToString("yyyy-MM-dd")
        Groups              = $Admin.Groups
        HasStandardAccount  = $Admin.HasStandardAccount
        MFARegistered       = $Admin.MFARegistered
        PasswordNeverExpires= $Admin.PasswordNeverExpires
        EmployeeID          = $Admin.EmployeeID
        RiskLevel           = $maxRisk
        Findings            = if ($risks.Count -gt 0) { $risks -join " | " } else { "Conforme" }
        AuditDate           = $now.ToString("yyyy-MM-dd")
    }

    $level = switch ($maxRisk) { "HIGH"{"HIGH"} "MEDIUM"{"WARN"} default{"OK"} }
    Write-Log $level "$($Admin.SamAccountName) [$maxRisk]$(if ($risks.Count) {' — ' + ($risks -join ' / ')})"
}

# ─── Export ────────────────────────────────────────────────────────────────────

$Findings | Export-Csv -Path $ReportFile -NoTypeInformation -Encoding UTF8 -Delimiter ";"

$high     = ($Findings | Where-Object RiskLevel -eq "HIGH").Count
$medium   = ($Findings | Where-Object RiskLevel -eq "MEDIUM").Count
$compliant= ($Findings | Where-Object RiskLevel -eq "OK").Count

Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════════════╗" -ForegroundColor White
Write-Host "║         AUDIT COMPTES ADMIN — $(Get-Date -Format 'dd/MM/yyyy HH:mm')               ║" -ForegroundColor White
Write-Host "╠══════════════════════════════════════════════════════════════╣" -ForegroundColor White
Write-Host "║  Comptes admin analysés    : $($AdminUsers.Count.ToString().PadRight(30))║" -ForegroundColor White
Write-Host "║  Conformes                 : $($compliant.ToString().PadRight(30))║" -ForegroundColor Green
Write-Host "║  RISQUE ÉLEVÉ  (HIGH)      : $($high.ToString().PadRight(30))║" -ForegroundColor Red
Write-Host "║  RISQUE MOYEN (MEDIUM)     : $($medium.ToString().PadRight(30))║" -ForegroundColor Yellow
Write-Host "╚══════════════════════════════════════════════════════════════╝" -ForegroundColor White
Write-Host ""
Write-Host "Points de contrôle :" -ForegroundColor Cyan
Write-Host "  → Tout compte admin DOIT avoir un compte standard séparé" -ForegroundColor White
Write-Host "  → MFA obligatoire sur tous les comptes admin (ISO 27001 A.8.5)" -ForegroundColor White
Write-Host "  → Service accounts dans groupes admin : justification documentée requise" -ForegroundColor White
Write-Host "  → Revue mensuelle des membres Domain Admins / GRP_IT_ADMINS" -ForegroundColor White
Write-Host ""

Write-Log "INFO" "=== FIN AUDIT ADMINS — $high HIGH / $medium MEDIUM / $compliant OK ==="
Write-Log "INFO" "Rapport : $ReportFile"
