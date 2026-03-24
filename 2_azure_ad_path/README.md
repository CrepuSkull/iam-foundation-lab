# Phase 2 — Migration Microsoft Entra ID

> Sécuriser et documenter la migration d'un AD on-premise vers Microsoft Entra ID.  
> **Principe fondamental : on migre un AD propre, pas un AD hérité.**  
> Cette phase ne démarre qu'après validation complète de la Phase 1 (AD Cleanup).

---

## Livrables

| Fichier | Contenu |
|---------|---------|
| `pre-migration-checklist.md` | 20 points de contrôle avant de lancer Azure AD Connect |
| `conditional-access-policies.md` | 5 modèles de politiques d'accès conditionnel (Zero Trust) |
| `rbac-entra-model.md` | Mapping rôles Entra ID ↔ groupes métier |
| `sync-validation.ps1` | Vérification intégrité post-synchronisation |

---

## Séquence d'exécution

```
1. Valider pre-migration-checklist.md    → Les 20 points doivent être au vert
2. Configurer Azure AD Connect           → Staging mode en premier
3. Première synchro en staging           → Analyser sans appliquer
4. sync-validation.ps1                  → Comparer AD source / Entra
5. Activation de la synchro             → Si validation OK
6. Déployer conditional-access-policies → MFA Admin en premier
7. Contrôle J+7                         → Ré-exécuter sync-validation.ps1
```

---

## Retour d'expérience — VM Buildings Solutions

Migration réalisée sur un périmètre de 300+ utilisateurs :

- **Prérequis bloquant découvert :** plusieurs comptes avec UPN en `@vmbuildings.local` — nécessitant une correction avant synchro
- **Orphelins détectés avant migration :** 12 comptes sans EmployeeID traités via `leaver.ps1` avant le lancement
- **Post-migration :** `sync-validation.ps1` a détecté 2 comptes non synchronisés (attribut `mail` manquant) — corrigés sous 24h
- **Accès conditionnel :** MFA imposé sur tous les comptes admin en semaine 1, puis étendu à tous les accès hors réseau

---

*Conformité : ISO 27001:2022 A.5.18, A.8.3 | NIST AC-2, AC-17, IA-2(1) | Microsoft Entra ID Best Practices*
