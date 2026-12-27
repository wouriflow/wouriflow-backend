# WouriFlow — Backend (`wouriflow-backend`)

API REST interne de la plateforme **WouriFlow** pour la gestion des dossiers de transit (conteneurs, pièces justificatives, extraction/contrôle documentaire IA assisté par l'humain, suivi des franchises et alertes surestaries).

> Positionnement : outil de gestion interne complémentaire aux systèmes officiels (CAMCIS, e-GUCE). Aucune déclaration douanière automatique.

## Stack technique

- **Java 21** (LTS)
- **Spring Boot `4.2.1`** (WebMVC, Data JPA, Security `7.2.1`, Validation, Actuator)
- **Maven Wrapper (`./mvnw`)** — Apache Maven **`3.9.12`**
- **PostgreSQL `17.12-alpine`** (via Docker Compose) + **pgAdmin `9.20`**
- **Flyway** (`classpath:db/migration`, Hibernate `ddl-auto: validate`)
- **OpenAPI / Swagger UI** (`springdoc-openapi-starter-webmvc-ui:3.3.0`)

## Prérequis

- JDK **21**
- **Docker** et **Docker Compose** (pour PostgreSQL et pgAdmin en local)

*(Maven global n'est pas nécessaire : utilise toujours `./mvnw` pour garantir la même version dans toute l'équipe.)*

## Démarrage rapide (local)

```bash
# 1. Configurer les variables d'environnement locales (ne jamais commiter .env)
cp .env.example .env
# Adapte les mots de passe dans .env si besoin

# 2. Démarrer PostgreSQL + pgAdmin (exposés uniquement sur 127.0.0.1)
docker compose up -d

# 3. Lancer l'API Spring Boot (profil dev actif par défaut)
./mvnw spring-boot:run
```

### URLs locales

| Service | URL |
|---|---|
| Healthcheck Actuator | `http://localhost:8080/actuator/health` |
| Infos Actuator | `http://localhost:8080/actuator/info` |
| Swagger UI | `http://localhost:8080/swagger-ui.html` |
| Spécification OpenAPI | `http://localhost:8080/v3/api-docs` |
| pgAdmin 4 | `http://localhost:5050` |

> **Connexion Postgres depuis pgAdmin** : utilise l'hôte **`postgres`** et le port **`5432`** (nom du service sur le réseau Docker `wouriflow-net`), avec les identifiants de ton `.env`.

> **Note `pgAdmin`** : `PGADMIN_CONFIG_SERVER_MODE` est à `"False"` dans `docker-compose.yml` pour un usage bureau local sur `127.0.0.1:5050`. Passe-le à `"True"` si tu préfères un écran de connexion même en local.

## Configuration IntelliJ IDEA

1. Ouvre le dossier `wouriflow-backend/` comme projet dans IntelliJ (ou ajoute `pom.xml` via *Add as Maven Project*).
2. **Project SDK** : Java **21**.
3. `Settings` → `Build, Execution, Deployment` → `Build Tools` → `Maven` :
   - **Maven home path** : `Use Maven wrapper` (Maven `3.9.12`).
   - **Importing → JDK for importer** : `Project SDK`.
4. Clique sur **Reload All Maven Projects**.

## Architecture interne (monolithe modulaire)

Le code est organisé **par module métier** (*package by feature*), aligné sur le cahier des charges (`M1`–`M10`) et en miroir du repo `wouriflow-frontend` :

```text
src/main/java/cm/wouriflow/api/
├── WouriflowBackendApplication.java
├── config/                     # Sécurité, OpenAPI, CORS, planification
├── common/                     # Transverses
│   ├── error/                  # Gestion globale des exceptions & format d'erreur
│   ├── security/               # Contexte utilisateur & isolation agence_id (EF-04)
│   └── web/                    # Pagination & utilitaires web
├── audit/                      # M10 (EF-48) : journal d'audit immuable (append-only)
├── auth/                       # M1  (EF-01..05) : auth, sessions, users, rôles, agences
├── clients/                    # M2  (EF-07..08) : fiches clients (NIU, RCCM)
├── dossiers/                   # M3 & M5 (EF-10..13, 24..27, 51, 53) : dossiers, conteneurs, statuts
├── documents/                  # M4  (EF-16..22, 52) : pièces, MIME, SHA-256, lien magique
│   └── storage/                # FileStoragePort (MinIO S3 / disque local)
├── ai/                         # IA-01 & IA-03 : extraction assistée & contrôle croisé
│   └── provider/               # AiExtractionProvider + fallback gracieux (ENF-17)
├── alerts/                     # M6  (EF-30..31) : barèmes surestaries, cron, alertes in-app
├── dashboard/                  # M9  (EF-45) : KPI & tableau de bord agence
└── settings/                   # M10 (EF-43, EF-49) : paramétrage agence & gabarits FR/EN
```

Convention interne de chaque module (à créer au besoin) :

```text
<module>/
├── web/            # Controllers REST (@Valid, zéro logique métier)
├── dto/            # Records Java 21 (requêtes / réponses)
├── service/        # Règles métier, @Transactional, vérif agence_id, audit
├── domain/         # Entités JPA, enums, logique domaine pure
└── repository/     # Interfaces Spring Data JPA
```

## Règles d'équipe

- **Frontières modules** : un module ne doit jamais injecter directement le `repository/` d'un autre module — il passe par son `service/`.
- **Isolation multi-agence (`EF-04`)** : `agence_id` provient toujours du contexte authentifié côté serveur, jamais du payload client.
- **DTOs** : utilise des `record` Java 21 ; n'expose jamais d'entité JPA directement dans un controller.
- **Flyway** : `ddl-auto: validate` est actif. Toute modification de schéma passe par une nouvelle migration (`V2__...sql`, `V3__...sql`). **Ne modifie jamais** une migration déjà commitée/appliquée.
- **Secrets** : ne commite jamais `.env`, clés privées ou mots de passe réels.
- **Git** : `main` (production) ← PR depuis `develop` (intégration) ← PR depuis les branches `feat/...`, `fix/...` ou `chore/...` créées depuis `develop`.

## Commandes utiles

```bash
./mvnw test-compile      # Vérifie la compilation (main + test)
./mvnw test              # Lance les tests
./mvnw package           # Génère le JAR exécutable dans target/
./mvnw -v                # Vérifie la version Maven/Java du wrapper
docker compose stop      # Arrête les conteneurs sans supprimer les données
docker compose down      # Arrête et supprime les conteneurs (conserve les volumes)
```
