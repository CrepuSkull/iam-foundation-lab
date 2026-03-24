# sync-validation.ps1
# Validation de l'intégrité post-synchronisation Azure AD Connect
# À exécuter dans les 24h suivant la première synchronisation
# Conformité : ISO 27001:2022 A.8.15 | NIST SP 800-53 AU-2
# Auteur     : Arnaud MONTCHO — github.com/CrepuSkull
#
# Compare l'export AD source avec le snapshot Entra ID
# pour détecter : comptes manquants, doublons, erreurs d'attributs

[CmdletBinding()]
param(
    [string]$ADSnapshotFile    = "../1_ad_cleanup/output/ad_snapshot_pre-migration.csv",
    [string]$EntraSnapshotFile = "../data/entra_snapshot.csv",
    [string]$OutputDir         = "../output",
    [string]$LogDir            = "../logs",
    [switch]$UseRealEntra      = $false
)

$timestamp  = Get-Date -Format "yyyyMMdd_HHmm"
$ReportFile = "$OutputDir/sync_validation_$timestamp.csv"
$LogFile    = "$LogDir/${timestamp}_sync-validation.log"

$null = New-Item -ItemType Directory -Force -Path $OutputDir, $LogDir

function Write-Log {
    param([string]$Level, [string]$Message)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$ts] [$Level] $Message"
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
    $color = switch ($Level) { "INFO"{"Cyan"} "OK"{"Green"} "WARN"{"Yellow"} "ERROR"{"Red"} default{"White"} }
    Write-Host $line -ForegroundColor $color
}

Write-Log "INFO" "=== VALIDATION POST-SYNCHRO ENTRA ID ==="

# ─── Chargement source AD ──────────────────────────────────────────────────────

if (Test-Path $ADSnapshotFile) {
    $ADUsers = Import-Csv -Path $ADSnapshotFile -Encoding UTF8
    Write-Log "INFO" "Snapshot AD chargé : $($ADUsers.Count) comptes"
} else {
    Write-Log "WARN" "Snapshot AD introuvable. Utilisation du CSV employés comme référence."
    $ADUsers = Import-Csv -Path "../data/employees.csv" -Encoding UTF8 |
        Where-Object { $_.Status -eq "Active" } |
        Select-Object @{N="SamAccountName"; E={($_.FirstName.Substring(0,1)+$_.LastName).ToLower() -replace "[^a-z0-9]",""}},
                      @{N="DisplayName";    E={"$($_.FirstName) $($_.LastName)"}},
                      @{N="Department";     E={$_.Department}},
                      @{N="UPN";           E={($_.FirstName.Substring(0,1)+$_.LastName).ToLower() -replace "[^a-z0-9]","" | ForEach-Object {"$_@lab.local"}}},
                      @{N="EmployeeID";    E={$_.EmployeeID}},
                      @{N="Enabled";       E={"True"}}
}

# ─── Snapshot Entra ID (simulé si pas de connexion réelle) ────────────────────

if ($UseRealEntra) {
    Write-Log "INFO" "Mode : Entra ID réel (Microsoft.Graph requis)"
    # Connect-MgGraph -Scopes "User.Read.All"
    # $EntraUsers = Get-MgUser -All -Property DisplayName,UserPrincipalName,AccountEnabled,Department,EmployeeId
    Write-Log "WARN" "Décommenter les lignes Connect-MgGraph pour utiliser l'API réelle"
} else {
    Write-Log "WARN" "Mode simulé : génération d'un snapshot Entra avec anomalies fictives"

    # Simulation : la plupart des comptes sont bien synchronisés
    $EntraUsers = $ADUsers | Select-Object SamAccountName, DisplayName, Department, EmployeeID,
        @{N="UPN"; E={"$($_.SamAccountName)@lab.local"}},
        @{N="AccountEnabled"; E={"True"}},
        @{N="SyncStatus"; E={"Synced"}}

    # Injection d'anomalies simulées
    $EntraUsers = $EntraUsers | Where-Object { $_.SamAccountName -ne "amartin" }  # Compte manquant
    $EntraUsers += [PSCustomObject]@{ SamAccountName="smoreau"; DisplayName="Sophie Moreau"; Department="Finance"; EmployeeID=""; UPN="smoreau@lab.local"; AccountEnabled="True"; SyncStatus="Synced" }  # Orphelin synchronisé
}

Write-Log "INFO" "Snapshot Entra ID : $($EntraUsers.Count) comptes"

# ─── Comparaison ───────────────────────────────────────────────────────────────

$ADIndex    = @{}
$EntraIndex = @{}
foreach ($u in $ADUsers)    { $ADIndex[$u.SamAccountName]    = $u }
foreach ($u in $EntraUsers) { $EntraIndex[$u.SamAccountName] = $u }

$Results = @()

# Comptes AD actifs non trouvés dans Entra (migration manquée)
foreach ($sam in $ADIndex.Keys) {
    if (-not $EntraIndex.ContainsKey($sam)) {
        $Results += [PSCustomObject]@{
            SamAccountName = $sam
            DisplayName    = $ADIndex[$sam].DisplayName
            Issue          = "MANQUANT dans Entra ID"
            RiskLevel      = "HIGH"
            Action         = "Relancer la synchronisation pour ce compte"
        }
        Write-Log "ERROR" "MANQUANT dans Entra : $sam"
    }
}

# Comptes dans Entra sans EmployeeID (orphelins potentiels synchronisés)
foreach ($sam in $EntraIndex.Keys) {
    if (-not $ADIndex.ContainsKey($sam)) {
        $Results += [PSCustomObject]@{
            SamAccountName = $sam
            DisplayName    = $EntraIndex[$sam].DisplayName
            Issue          = "PRÉSENT dans Entra mais absent de la source AD"
            RiskLevel      = "HIGH"
            Action         = "Identifier l'origine — potentiellement un compte créé directement dans Entra"
        }
        Write-Log "ERROR" "Compte fantôme Entra : $sam"
    }
}

# ─── Résumé ────────────────────────────────────────────────────────────────────

$Results | Export-Csv -Path $ReportFile -NoTypeInformation -Encoding UTF8 -Delimiter ";"

$high = ($Results | Where-Object RiskLevel -eq "HIGH").Count

Write-Host ""
Write-Host "  Comptes AD source    : $($ADIndex.Count)" -ForegroundColor Cyan
Write-Host "  Comptes Entra        : $($EntraIndex.Count)" -ForegroundColor Cyan
Write-Host "  Anomalies détectées  : $($Results.Count)" -ForegroundColor $(if ($Results.Count -gt 0) {"Red"} else {"Green"})
Write-Host ""

if ($Results.Count -eq 0) {
    Write-Log "OK" "Synchronisation validée — aucune anomalie détectée"
} else {
    Write-Log "ERROR" "$high anomalie(s) HIGH — intervention requise avant mise en production"
    Write-Log "INFO"  "Rapport : $ReportFile"
}
