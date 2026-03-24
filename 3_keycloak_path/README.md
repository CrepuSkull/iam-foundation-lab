# Phase 3 — Fédération Keycloak *(en cours)*

> Objectif : configurer une fédération d'identité SAML/OIDC entre Microsoft Entra ID  
> et Keycloak pour les environnements multi-cloud ou hétérogènes.

---

## Pourquoi Keycloak ?

Dans les environnements où toutes les applications ne supportent pas Entra ID nativement  
(applications on-premise, open source, multi-cloud), un Identity Provider intermédiaire  
comme Keycloak permet de centraliser l'authentification via des protocoles standards  
(SAML 2.0, OpenID Connect / OAuth 2.0).

Cas d'usage cibles :
- PME avec applications métier non compatibles Azure AD
- Environnements multi-cloud (AWS + Azure + on-premise)
- Organisations souhaitant réduire leur dépendance à un seul fournisseur cloud

---

## Architecture cible documentée

```
Utilisateur
    │
    ▼
Microsoft Entra ID (IdP principal)
    │  SAML 2.0 / OIDC (fédération)
    ▼
Keycloak (Identity Broker)
    │
    ├──► Application A (SAML)
    ├──► Application B (OIDC)
    └──► Application C (LDAP/Kerberos legacy)
```

**Flux d'authentification :**
1. L'utilisateur accède à une application fédérée
2. Keycloak redirige vers Entra ID (IdP de confiance)
3. Entra ID authentifie (MFA inclus)
4. Keycloak reçoit le jeton et le transmet à l'application
5. L'utilisateur accède sans ré-authentification (SSO)

---

## Roadmap d'implémentation

| Étape | Description | Statut |
|-------|-------------|--------|
| 1 | Installation Keycloak (Docker) | 🔜 Prévu |
| 2 | Configuration realm `lab.local` | 🔜 Prévu |
| 3 | Entra ID comme Identity Provider externe | 🔜 Prévu |
| 4 | Application OIDC de test | 🔜 Prévu |
| 5 | Application SAML de test | 🔜 Prévu |
| 6 | Mapping attributs Entra → Keycloak → Application | 🔜 Prévu |
| 7 | Documentation et procédures | 🔜 Prévu |

---

## Références

- [Documentation officielle Keycloak](https://www.keycloak.org/documentation)
- [Keycloak + Azure AD — Microsoft Docs](https://learn.microsoft.com/en-us/azure/active-directory/saas-apps/keycloak-tutorial)
- [OpenID Connect Core 1.0](https://openid.net/specs/openid-connect-core-1_0.html)
- [SAML 2.0 Technical Overview](https://docs.oasis-open.org/security/saml/Post2.0/sstc-saml-tech-overview-2.0.html)

---

*Cette phase sera complétée et documentée progressivement.*  
*L'architecture est stable ; l'implémentation est en cours de réalisation en environnement lab.*
