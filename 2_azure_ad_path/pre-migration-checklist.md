# Checklist Pré-Migration — Active Directory → Microsoft Entra ID

> 20 points de contrôle à valider avant de lancer Azure AD Connect.  
> Basé sur l'expérience de la migration de 300+ identités chez VM Buildings Solutions.  
> Conformité : ISO 27001:2022 A.5.18 | NIST SP 800-53 AC-2 | Microsoft Entra ID Best Practices

---

## Bloc 1 — Prérequis AD (à compléter AVANT toute synchro)

| # | Contrôle | Statut | Commentaire |
|---|----------|--------|-------------|
| 1 | Tous les comptes à désactiver sont désactivés (leavers) | ☐ | Exécuter `audit-accounts.ps1` |
| 2 | Aucun compte orphelin actif (sans EmployeeID / sans source RH) | ☐ | Rapport audit comptes |
| 3 | Comptes admin avec compte standard séparé | ☐ | Rapport audit-admins.ps1 |
| 4 | Attribut `mail` renseigné pour tous les comptes à migrer | ☐ | Requis pour UPN Entra |
| 5 | UPN cohérent avec le domaine cible (@domaine.com) | ☐ | Évite les conflits post-synchro |
| 6 | Pas de doublons sur `proxyAddresses` | ☐ | Bloque la synchro si présent |
| 7 | `EmployeeID` renseigné pour tous les comptes actifs | ☐ | Source de vérité RH |
| 8 | Groupes AD nommés selon convention RBAC documentée | ☐ | rbac-entra-model.md |

---

## Bloc 2 — Configuration Azure AD Connect

| # | Contrôle | Statut | Commentaire |
|---|----------|--------|-------------|
| 9 | Compte de service dédié créé (droits minimaux) | ☐ | Pas de Domain Admin pour AAD Connect |
| 10 | Staging mode activé pour la première synchro | ☐ | Permet de valider sans appliquer |
| 11 | OUs à synchroniser explicitement sélectionnées | ☐ | Exclure OU Quarantine, OU Service |
| 12 | Filtrage par groupe activé si migration partielle | ☐ | Éviter de migrer tout l'AD |
| 13 | Password Hash Sync ou Pass-through Auth défini | ☐ | Selon politique sécurité |
| 14 | Sync cycle initial validé en staging avant activation | ☐ | Contrôle obligatoire |

---

## Bloc 3 — Post-synchronisation (J+1)

| # | Contrôle | Statut | Commentaire |
|---|----------|--------|-------------|
| 15 | Nombre de comptes Entra ID = nombre attendu (± tolérance) | ☐ | Exécuter sync-validation.ps1 |
| 16 | Aucune erreur de synchro dans Azure AD Connect Health | ☐ | Vérifier le portail AAD Connect |
| 17 | Groupes synchronisés correctement mappés | ☐ | Comparer AD / Entra |
| 18 | Comptes désactivés dans AD = désactivés dans Entra | ☐ | Tester sur 5 comptes sample |
| 19 | MFA activé sur au moins tous les comptes admin | ☐ | Priorité absolue |
| 20 | Politique d'accès conditionnel de base activée | ☐ | Voir conditional-access-policies.md |

---

## Points d'attention critiques

### Le piège du compte orphelin migré
Un compte orphelin dans l'AD sera synchronisé dans Entra ID et y survivra.  
**→ Règle absolue : l'audit AD (Phase 1) doit être terminé et validé avant toute synchro.**

### Le piège du PasswordNeverExpires
Ces comptes ne déclenchent pas de changement de mot de passe lors de la migration.  
**→ Forcer un changement au prochain logon sur tous les comptes concernés avant la synchro.**

### Le piège des UPN en @domaine.local
Azure AD Connect ne peut pas synchroniser des UPN en `.local`.  
**→ Vérifier que tous les UPN sont en `@domaine.com` avant de lancer.**

---

*Conformité : ISO 27001:2022 A.5.18 | NIST AC-2 | Microsoft Entra ID Deployment Guide*
