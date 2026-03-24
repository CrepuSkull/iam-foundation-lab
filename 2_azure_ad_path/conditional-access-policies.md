# Politiques d'Accès Conditionnel — Microsoft Entra ID

> Modèles de règles d'accès conditionnel appliqués post-migration.  
> Ces politiques constituent le premier niveau de Zero Trust Architecture.  
> Conformité : ISO 27001:2022 A.8.3 | NIST SP 800-53 AC-17, IA-2(1) | FINMA Circ. 2023/1

---

## Principe Zero Trust appliqué

> *"Ne jamais faire confiance, toujours vérifier."*

Chaque tentative d'accès est évaluée selon 4 signaux :
1. **Identité** — Qui demande l'accès ? (compte, rôle, groupe)
2. **Appareil** — Le device est-il conforme ? (Intune, MDM)
3. **Localisation** — D'où vient la connexion ? (pays, IP nommée)
4. **Application** — Quelle ressource est demandée ?

---

## Politique 1 — MFA obligatoire pour tous les comptes admin

| Paramètre | Valeur |
|-----------|--------|
| **Nom** | `POLICY-001 — MFA Admin Required` |
| **Utilisateurs ciblés** | Membres de GRP_IT_ADMINS, Domain Admins |
| **Applications** | Toutes les applications cloud |
| **Condition** | Toujours (pas d'exception localisation) |
| **Contrôle d'accès** | Exiger MFA |
| **Mode** | Report-only → Activé après validation 48h |
| **Priorité** | 🔴 CRITIQUE — activer en premier |

**Justification :** Les comptes admin sont la cible #1 des attaques.  
Un compte admin sans MFA annule tous les autres contrôles IAM.

---

## Politique 2 — MFA sur accès hors réseau d'entreprise

| Paramètre | Valeur |
|-----------|--------|
| **Nom** | `POLICY-002 — MFA Hors Réseau` |
| **Utilisateurs ciblés** | Tous les utilisateurs |
| **Applications** | Toutes |
| **Condition** | Localisation ≠ IP nommées (réseau d'entreprise) |
| **Contrôle d'accès** | Exiger MFA |
| **Mode** | Report-only → Activé après validation |
| **Priorité** | 🔴 HAUTE |

---

## Politique 3 — Blocage des pays hors périmètre

| Paramètre | Valeur |
|-----------|--------|
| **Nom** | `POLICY-003 — Blocage Géolocalisation` |
| **Utilisateurs ciblés** | Tous sauf comptes d'urgence (break-glass) |
| **Applications** | Toutes |
| **Condition** | Localisation = pays non autorisés |
| **Contrôle d'accès** | Bloquer l'accès |
| **Pays autorisés** | France, Suisse, Luxembourg (adapter selon contexte) |
| **Priorité** | 🟡 MOYENNE |

---

## Politique 4 — Conformité device obligatoire (comptes sensibles)

| Paramètre | Valeur |
|-----------|--------|
| **Nom** | `POLICY-004 — Device Compliance Finance/RH` |
| **Utilisateurs ciblés** | Membres GRP_FINANCE_USERS, GRP_RH_USERS |
| **Applications** | SharePoint, Exchange, ERP |
| **Condition** | Device non marqué "conforme" dans Intune |
| **Contrôle d'accès** | Exiger que le device soit conforme OU joindre Azure AD |
| **Priorité** | 🟡 MOYENNE |

**Justification :** Les données Finance et RH sont à sensibilité élevée.  
Un device non géré ne doit pas pouvoir accéder à ces ressources.

---

## Politique 5 — Compte d'urgence (Break-Glass)

| Paramètre | Valeur |
|-----------|--------|
| **Nom** | `POLICY-EMERGENCY — Break-Glass Exclusion` |
| **Comptes concernés** | 2 comptes break-glass nommés (hors synchro AD) |
| **Règle** | Exclus de TOUTES les politiques d'accès conditionnel |
| **Alerting** | Alerte immédiate si connexion détectée |
| **Stockage credentials** | Coffre physique sécurisé — 2 personnes requises |

> ⚠️ Les comptes break-glass doivent être testés trimestriellement  
> et leurs connexions auditées. Un accès non planifié = incident de sécurité.

---

## Ordre de déploiement recommandé

```
Semaine 1 : POLICY-001 (MFA Admin)      → Report-only 48h → Activer
Semaine 2 : POLICY-002 (MFA hors réseau) → Report-only 48h → Activer
Semaine 3 : POLICY-003 (Géolocalisation) → Report-only 72h → Activer
Semaine 4 : POLICY-004 (Device compliance) → Après déploiement Intune
```

**Règle d'or :** Toujours déployer en **Report-only** d'abord.  
Analyser le rapport d'impact avant d'activer. Ne jamais activer directement en production.

---

## Comptes à exclure systématiquement des politiques

- Comptes de service (sync, backup, monitoring)
- Comptes Azure AD Connect
- Comptes break-glass (POLICY-EMERGENCY)

> Ces exclusions doivent être documentées et révisées trimestriellement.

---

*Conformité : ISO 27001:2022 A.8.3 | NIST AC-17, IA-2(1) | CIS Microsoft 365 Foundations Benchmark*
