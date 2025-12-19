IAM Foundation Lab

> Un laboratoire d’apprentissage concret sur l’Identity & Access Management (IAM)  
> Par [Arnaud MONTCHO](https://www.linkedin.com/in/arnaudmontcho/) — IT Consultant en reconversion vers la cybersécurité (IAM focus)

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](https://opensource.org/licenses/MIT)

---

Objectif du projet

Ce lab personnel vise à :
- Consolider mes connaissances en "Identity & Access Management",
- Simuler les tâches clés d’un "IAM Administrator Junior",
- Documenter un "pipeline reproductible" allant de l’audit d’un Active Directory hérité à la fédération d’identité cloud (Azure AD) et open source (Keycloak),
- Créer une preuve tangible de compétences pour les entretiens.

Ce n’est pas une infrastructure d’entreprise, mais un outil pédagogique rigoureux basé sur les bonnes pratiques (NIST, ISO 27001, Zero Trust).

---

## 🧪 Architecture du lab

```text
iam-foundation-lab/
├── README.md
├── 1_ad_cleanup/              → Audit & nettoyage AD hérité
├── 2_azure_ad_path/           → Migration identité cloud (Microsoft Entra ID)
├── 3_keycloak_path/           → Fédération avec Keycloak (SAML/OIDC)
└── LICENSE
