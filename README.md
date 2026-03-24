# IAM Foundation Lab

> Laboratoire pratique couvrant le spectre complet de la transformation IAM :  
> de l'audit d'un Active Directory hérité à la migration cloud (Microsoft Entra ID)  
> et à la fédération d'identité open source (Keycloak — SAML/OIDC).  
>
> Méthodologie : TOGAF ADM · ISO 27001:2022 · NIST SP 800-53 · Zero Trust Architecture

---

## Contexte

Ce lab documente une démarche d'**audit-remédiation IAM** structurée en trois phases,  
correspondant aux étapes que j'applique en mission de conseil :

1. **Assainir** le référentiel d'identités existant (AD hérité, comptes orphelins, dérives RBAC)
2. **Migrer** vers une gestion des identités cloud-native (Microsoft Entra ID)
3. **Fédérer** avec une solution open source pour les environnements hétérogènes (Keycloak)

> Ce lab est le prolongement documenté de missions réelles :  
> migration AD → Entra ID (300+ identités, VM Buildings Solutions),  
> mise en œuvre des politiques d'accès conditionnel et enforcement RBAC,  
> audit post-migration et suppression des comptes orphelins.

---

## Architecture du projet

```
iam-foundation-lab/
├── README.md
├── 1_ad_cleanup/              → Audit & assainissement du référentiel AD hérité
│   ├── audit-accounts.ps1     → Détection comptes inactifs, orphelins, sans groupe
│   ├── audit-admins.ps1       → Inventaire et analyse des comptes à privilèges élevés
│   ├── export-ad-snapshot.ps1 → Export de l'état AD pour comparaison avant/après
│   └── README.md
├── 2_azure_ad_path/           → Migration identité cloud (Microsoft Entra ID)
│   ├── pre-migration-checklist.md
│   ├── conditional-access-policies.md
│   ├── rbac-entra-model.md
│   ├── sync-validation.ps1    → Vérification post-synchro Azure AD Connect
│   └── README.md
├── 3_keycloak_path/           → Fédération SAML/OIDC (en cours)
│   ├── architecture.md        → Modèle de fédération documenté
│   └── README.md
└── LICENSE
```

---

## Relation avec IAM-Lab-Identity-Lifecycle

Ces deux repos couvrent des couches complémentaires de l'IAM :

| Repo | Couche | Focus |
|------|--------|-------|
| **iam-foundation-lab** | Architecture & Migration | Audit AD, migration Entra ID, fédération |
| **[IAM-Lab-Identity-Lifecycle](../IAM-Lab-Identity-Lifecycle)** | Opérationnel | Automatisation JML, RBAC, revues d'accès |

---

## Phase 1 — AD Cleanup

**Objectif :** produire un état des lieux exploitable en < 1 heure sur un AD hérité.

Scripts disponibles dans `1_ad_cleanup/` :

| Script | Ce qu'il détecte | Référentiel |
|--------|-----------------|-------------|
| `audit-accounts.ps1` | Comptes inactifs (+90j), sans groupe, désactivés actifs | NIST AC-2(3) |
| `audit-admins.ps1` | Membres Domain Admins, comptes admin sans MFA, doublons | ISO 27001 A.8.2 |
| `export-ad-snapshot.ps1` | Export complet pour comparaison avant/après migration | ISO 27001 A.8.15 |

---

## Phase 2 — Migration Entra ID

**Objectif :** documenter et sécuriser la migration AD → Microsoft Entra ID.

Livrables disponibles dans `2_azure_ad_path/` :

- **Checklist pré-migration** : 20 points de contrôle avant de lancer Azure AD Connect
- **Politiques d'accès conditionnel** : modèles de règles (MFA, localisation, conformité device)
- **Modèle RBAC Entra** : mapping rôles Azure AD ↔ groupes métier
- **Script de validation post-synchro** : vérification de l'intégrité après synchronisation

---

## Phase 3 — Fédération Keycloak *(en cours)*

**Objectif :** configurer une fédération SAML/OIDC entre Entra ID et Keycloak  
pour les environnements multi-cloud ou hybrides.

Architecture documentée. Implémentation en cours.

---

## Conformité

| Contrôle | ISO 27001:2022 | NIST SP 800-53 | Phase |
|----------|---------------|----------------|-------|
| Audit comptes inactifs | A.5.18 | AC-2(3) | 1 |
| Inventaire comptes à privilèges | A.8.2 | AC-6 | 1 |
| Traçabilité pré/post migration | A.8.15 | AU-2 | 2 |
| Politiques d'accès conditionnel | A.8.3 | AC-17 | 2 |
| MFA obligatoire (comptes admin) | A.8.5 | IA-2(1) | 2 |
| Fédération d'identité (SSO) | A.5.16 | IA-8 | 3 |

---

## Auteur

**Arnaud MONTCHO** — Consultant IAM / IGA  
[github.com/CrepuSkull](https://github.com/CrepuSkull)

Disponible pour missions freelance — FR / Suisse Romande / Luxembourg  
Sur site · Télétravail · Hybride · Déplacements acceptés
