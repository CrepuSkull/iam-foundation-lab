# Phase 1 — AD Cleanup

> Audit et assainissement d'un référentiel Active Directory hérité.  
> Point de départ de toute mission IAM : **on ne migre pas ce qu'on n'a pas nettoyé.**

---

## Pourquoi commencer par l'audit AD ?

Un AD hérité accumule systématiquement de la dette identitaire :
- Comptes d'anciens collaborateurs toujours actifs
- Comptes de service avec des droits excessifs jamais révisés
- Comptes sans propriétaire identifiable (no EmployeeID)
- Administrateurs sans MFA, avec mot de passe qui n'expire jamais

**Ces dérives sont les premières vérifiées lors d'un audit ISO 27001 ou FINMA.**  
Ce module produit un rapport exploitable en moins d'une heure.

---

## Scripts disponibles

### `audit-accounts.ps1` — Audit général des comptes
Détecte en une exécution :
- Comptes actifs sans connexion depuis 90+ jours
- Comptes désactivés toujours membres de groupes
- Comptes sans groupe (hors modèle RBAC)
- `PasswordNeverExpires = True`
- Comptes sans EmployeeID (non traçables vers la source RH)

```powershell
# Mode lab (données simulées)
.\audit-accounts.ps1

# Mode production (AD réel, RSAT requis)
.\audit-accounts.ps1 -UseRealAD -InactivityDays 90
```

**Sortie :** rapport CSV + résumé exécutif texte dans `../output/`

---

### `audit-admins.ps1` — Audit des comptes à privilèges
Se concentre sur la surface d'attaque critique :
- Membres des groupes admin (Domain Admins, GRP_IT_ADMINS)
- Comptes admin sans compte standard séparé (violation SoD)
- Comptes admin sans MFA enregistré
- Service accounts dans groupes admin
- Comptes admin inactifs (seuil : 30 jours, plus strict)

```powershell
.\audit-admins.ps1

# Cibler des groupes spécifiques
.\audit-admins.ps1 -AdminGroups "Domain Admins,GRP_IT_ADMINS,Backup Operators"
```

---

### `export-ad-snapshot.ps1` — Export état AD
Capture l'état complet de l'AD avant intervention.  
Permet la **comparaison avant/après** pour prouver l'assainissement.

```powershell
.\export-ad-snapshot.ps1 -Label "pre-migration"
```

---

## Workflow recommandé

```
1. export-ad-snapshot.ps1 --label "baseline"     → Photographie initiale
2. audit-accounts.ps1                             → Identifier les dérives
3. audit-admins.ps1                               → Analyser les privilèges
4. Remédiation (manuelle ou via leaver.ps1)       → Corriger les HIGH en priorité
5. export-ad-snapshot.ps1 --label "post-cleanup"  → Comparer avec la baseline
6. Documenter les actions dans le rapport d'audit  → Preuve pour l'auditeur
```

---

## Lien avec la migration Entra ID

Un AD assaini avant migration évite de **transférer la dette dans le cloud**.  
Les comptes orphelins migrés deviennent des risques Entra ID.  
→ Voir [Phase 2 — Azure AD Path](../2_azure_ad_path/README.md)

---

*Conformité : ISO 27001:2022 A.5.18, A.8.2 | NIST SP 800-53 AC-2(3), AC-6*
