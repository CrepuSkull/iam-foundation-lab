# audit-accounts.ps1
# Audit complet du référentiel Active Directory — Comptes utilisateurs
# "Photographie de l'état AD" — point de départ de toute mission IAM
# Conformité : ISO 27001:2022 A.5.18 | NIST SP 800-53 AC-2(3)
# Auteur     : Arnaud MONTCHO — github.com/CrepuSkull
#
# Ce script produit un rapport en 4 catégories :
#   → Comptes actifs sans connexion depuis N jours (inactifs non détectés)
#   → Comptes désactivés toujours membres de groupes sensibles
#   → Comptes sans groupe d'appartenance (hors modèle RBAC)
#   → Comptes dont le mot de passe n'expire jamais (PasswordNeverExpires)
#
# En lab (sans AD réel) : utilise un jeu de données simulé.
# En production        : décommenter les blocs Get-ADUser.

[CmdletBinding()]
param(
    [string]$OutputDir      = "../output",
    [string]$LogDir         = "../logs",
    [int]   $InactivityDays = 90,
    [switch]$UseRealAD      = $false    # Passer à $true en environnement AD réel
)

# ─── Initialisation ────────────────────────────────────────────────────────────

$timestamp  = Get-Date -Format "yyyyMMdd_HHmm"
$ReportFile = "$OutputDir/ad_audit_accounts_$timestamp.csv"
$SummaryFile= "$OutputDir/ad_audit_summary_$timestamp.txt"
$LogFile    = "$LogDir/${timestamp}_audit-accounts.log"

$null = New-Item -ItemType Directory -Force -Path $OutputDir
$null = New-Item -ItemType Directory -Force -Path $LogDir

function Write-Log {
    param([string]$Level, [string]$Message)
    $ts   = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$ts] [$Level] $Message"
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
    $color = switch ($Level) {
        "INFO"  { "Cyan" }    "OK"   { "Green" }
        "WARN"  { "Yellow" }  "HIGH" { "Red" }
        default { "White" }
    }
    Write-Host $line -ForegroundColor $color
}

Write-Log "INFO" "=== AUDIT AD — COMPTES UTILISATEURS ==="
Write-Log "INFO" "Seuil d'inactivité : $InactivityDays jours"

# ─── Source de données ─────────────────────────────────────────────────────────

if ($UseRealAD) {
    # ── Environnement AD réel ───────────────────────────────────────────────────
    # Requiert le module ActiveDirectory (RSAT)
    Write-Log "INFO" "Mode : Active Directory réel"
    try {
        Import-Module ActiveDirectory -ErrorAction Stop
        $ADUsers = Get-ADUser -Filter * -Properties `
            SamAccountName, DisplayName, Department, Title, Enabled,
            LastLogonDate, MemberOf, PasswordNeverExpires,
            PasswordLastSet, WhenCreated, EmployeeID |
            Select-Object SamAccountName, DisplayName, Department, Title,
                Enabled, LastLogonDate, PasswordNeverExpires,
                PasswordLastSet, WhenCreated, EmployeeID,
                @{N="MemberOf"; E={($_.MemberOf | ForEach-Object {
                    (Get-ADGroup $_).Name }) -join ";"}}
    } catch {
        Write-Log "HIGH" "Module ActiveDirectory indisponible : $_"
        Write-Log "WARN" "Basculement sur jeu de données simulé"
        $UseRealAD = $false
    }
}

if (-not $UseRealAD) {
    # ── Jeu de données simulé (lab sans AD) ────────────────────────────────────
    Write-Log "WARN" "Mode : Données simulées (lab). Décommenter UseRealAD pour un AD réel."
    $now = Get-Date
    $ADUsers = @(
        # Comptes sains
        [PSCustomObject]@{ SamAccountName="jdupont";     DisplayName="Jean Dupont";      Department="Finance";   Title="Comptable";            Enabled=$true;  LastLogonDate=$now.AddDays(-5);   PasswordNeverExpires=$false; PasswordLastSet=$now.AddDays(-45);  WhenCreated=(Get-Date "2022-03-01"); EmployeeID="E001"; MemberOf="GRP_FINANCE_USERS;GRP_ALL_EMPLOYEES" }
        [PSCustomObject]@{ SamAccountName="slefebvre";   DisplayName="Sarah Lefebvre";    Department="IT";        Title="Développeur";          Enabled=$true;  LastLogonDate=$now.AddDays(-2);   PasswordNeverExpires=$false; PasswordLastSet=$now.AddDays(-30);  WhenCreated=(Get-Date "2021-06-15"); EmployeeID="E002"; MemberOf="GRP_IT_USERS;GRP_ALL_EMPLOYEES" }
        [PSCustomObject]@{ SamAccountName="amartin";     DisplayName="Arnaud Martin";     Department="RH";        Title="Gestionnaire RH";      Enabled=$true;  LastLogonDate=$now.AddDays(-1);   PasswordNeverExpires=$false; PasswordLastSet=$now.AddDays(-20);  WhenCreated=(Get-Date "2023-01-10"); EmployeeID="E003"; MemberOf="GRP_RH_USERS;GRP_ALL_EMPLOYEES" }
        # Compte inactif non détecté
        [PSCustomObject]@{ SamAccountName="pduval";      DisplayName="Pierre Duval";      Department="IT";        Title="Technicien";           Enabled=$true;  LastLogonDate=$now.AddDays(-95);  PasswordNeverExpires=$false; PasswordLastSet=$now.AddDays(-200); WhenCreated=(Get-Date "2020-05-10"); EmployeeID="E099"; MemberOf="GRP_IT_USERS" }
        # Compte sans EmployeeID (orphelin potentiel)
        [PSCustomObject]@{ SamAccountName="smoreau";     DisplayName="Sophie Moreau";     Department="Finance";   Title="";                     Enabled=$true;  LastLogonDate=$now.AddDays(-15);  PasswordNeverExpires=$false; PasswordLastSet=$now.AddDays(-60);  WhenCreated=(Get-Date "2019-11-20"); EmployeeID="";     MemberOf="GRP_FINANCE_USERS" }
        # Compte désactivé avec groupe sensible
        [PSCustomObject]@{ SamAccountName="nfontaine";   DisplayName="Nadia Fontaine";    Department="Marketing"; Title="Chef de Projet";       Enabled=$false; LastLogonDate=$now.AddDays(-120); PasswordNeverExpires=$false; PasswordLastSet=$now.AddDays(-400); WhenCreated=(Get-Date "2021-02-01"); EmployeeID="E006"; MemberOf="GRP_MARKETING_USERS;GRP_ALL_EMPLOYEES" }
        # Compte sans groupe (hors RBAC)
        [PSCustomObject]@{ SamAccountName="stagiaireX";  DisplayName="Stagiaire X";       Department="RH";        Title="Stagiaire";            Enabled=$true;  LastLogonDate=$now.AddDays(-3);   PasswordNeverExpires=$false; PasswordLastSet=$now.AddDays(-10);  WhenCreated=(Get-Date "2024-09-01"); EmployeeID="";     MemberOf="" }
        # Compte avec PasswordNeverExpires
        [PSCustomObject]@{ SamAccountName="ancien.admin";DisplayName="Ancien Admin SI";   Department="IT";        Title="Admin Système";        Enabled=$true;  LastLogonDate=$now.AddDays(-200); PasswordNeverExpires=$true;  PasswordLastSet=$now.AddDays(-500); WhenCreated=(Get-Date "2015-03-15"); EmployeeID="";     MemberOf="GRP_IT_ADMINS;GRP_IT_USERS" }
        # Service account (cas particulier)
        [PSCustomObject]@{ SamAccountName="svc_backup";  DisplayName="Service Backup";    Department="IT";        Title="Service Account";      Enabled=$true;  LastLogonDate=$now.AddDays(-1);   PasswordNeverExpires=$true;  PasswordLastSet=$now.AddDays(-730); WhenCreated=(Get-Date "2018-01-01"); EmployeeID="";     MemberOf="GRP_IT_ADMINS" }
    )
    Write-Log "INFO" "Jeu simulé : $($ADUsers.Count) comptes chargés"
}

# ─── Analyse ───────────────────────────────────────────────────────────────────

$Findings = @()
$now      = Get-Date

foreach ($User in $ADUsers) {

    $risks   = @()
    $maxRisk = "OK"

    function Set-Risk { param($r) if ($r -eq "HIGH" -or ($r -eq "MEDIUM" -and $maxRisk -ne "HIGH")) { $script:maxRisk = $r } }

    # Check 1 — Inactivité prolongée sur compte actif
    if ($User.Enabled -and $User.LastLogonDate) {
        $days = ($now - $User.LastLogonDate).Days
        if ($days -ge $InactivityDays) {
            $risks += "Inactif depuis $days jours"
            Set-Risk "HIGH"
        }
    }

    # Check 2 — Compte désactivé encore membre de groupes
    if (-not $User.Enabled -and -not [string]::IsNullOrWhiteSpace($User.MemberOf)) {
        $risks += "Désactivé mais membre de : $($User.MemberOf)"
        Set-Risk "MEDIUM"
    }

    # Check 3 — Aucun groupe d'appartenance
    if ($User.Enabled -and [string]::IsNullOrWhiteSpace($User.MemberOf)) {
        $risks += "Aucun groupe — hors modèle RBAC"
        Set-Risk "MEDIUM"
    }

    # Check 4 — PasswordNeverExpires
    if ($User.PasswordNeverExpires -and $User.Enabled) {
        $risks += "PasswordNeverExpires = True"
        Set-Risk "MEDIUM"
    }

    # Check 5 — Aucun EmployeeID (non traçable vers source RH)
    if ([string]::IsNullOrWhiteSpace($User.EmployeeID) -and $User.Enabled) {
        $risks += "EmployeeID absent — compte non traçable RH"
        Set-Risk "MEDIUM"
    }

    if ($maxRisk -ne "OK") {
        $Findings += [PSCustomObject]@{
            SamAccountName      = $User.SamAccountName
            DisplayName         = $User.DisplayName
            Department          = $User.Department
            Title               = $User.Title
            Enabled             = $User.Enabled
            LastLogonDate       = if ($User.LastLogonDate) { $User.LastLogonDate.ToString("yyyy-MM-dd") } else { "Jamais" }
            PasswordNeverExpires= $User.PasswordNeverExpires
            EmployeeID          = $User.EmployeeID
            MemberOf            = $User.MemberOf
            RiskLevel           = $maxRisk
            Findings            = $risks -join " | "
            AuditDate           = $now.ToString("yyyy-MM-dd")
        }
        $level = if ($maxRisk -eq "HIGH") { "HIGH" } else { "WARN" }
        Write-Log $level "$($User.SamAccountName) [$maxRisk] — $($risks -join ' / ')"
    }
}

# ─── Export ────────────────────────────────────────────────────────────────────

$Findings | Export-Csv -Path $ReportFile -NoTypeInformation -Encoding UTF8 -Delimiter ";"

$high   = ($Findings | Where-Object RiskLevel -eq "HIGH").Count
$medium = ($Findings | Where-Object RiskLevel -eq "MEDIUM").Count
$total  = $ADUsers.Count

$summary = @"
╔══════════════════════════════════════════════════════════════════╗
║         AUDIT AD — COMPTES UTILISATEURS — $(Get-Date -Format 'dd/MM/yyyy')            ║
╠══════════════════════════════════════════════════════════════════╣
║  Comptes analysés          : $($total.ToString().PadRight(32))║
║  Comptes sans anomalie     : $(($total - $Findings.Count).ToString().PadRight(32))║
║  Anomalies détectées       : $($Findings.Count.ToString().PadRight(32))║
╠══════════════════════════════════════════════════════════════════╣
║  ⚠  RISQUE ÉLEVÉ  (HIGH)   : $($high.ToString().PadRight(32))║
║  ⚡  RISQUE MOYEN (MEDIUM) : $($medium.ToString().PadRight(32))║
╠══════════════════════════════════════════════════════════════════╣
║  Rapport CSV               : $($ReportFile.Split('/')[-1].PadRight(32))║
╚══════════════════════════════════════════════════════════════════╝

Actions recommandées :
  HIGH   → Désactivation immédiate via leaver.ps1 (confirmer avec RH)
  MEDIUM → Investiguer, corriger sous 30 jours, documenter la décision
           - Comptes désactivés : supprimer de tous les groupes
           - Hors RBAC : affecter à un groupe ou désactiver
           - PasswordNeverExpires : forcer changement au prochain logon
           - Sans EmployeeID : rapprocher avec RH ou traiter comme orphelin

Conformité :
  ISO 27001:2022 A.5.18 — Gestion des droits d'accès
  NIST SP 800-53 AC-2(3) — Désactivation des comptes inactifs
"@

Set-Content -Path $SummaryFile -Value $summary -Encoding UTF8
Write-Host $summary

Write-Log "INFO" "=== FIN AUDIT — $($Findings.Count) anomalie(s) sur $total comptes ==="
Write-Log "INFO" "Rapport : $ReportFile"
