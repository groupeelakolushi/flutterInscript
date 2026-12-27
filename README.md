# Boutique CNDCI — application de vente en ligne

Application Flutter (web, Android, Windows) avec une API PHP et une base MySQL :
un **espace visiteur** pour parcourir le catalogue et commander, un **espace
administrateur** protégé par e-mail + mot de passe pour gérer les produits et
suivre les commandes.

## Objectif

Permettre à une boutique de vendre en ligne : le visiteur consulte les produits,
remplit son panier, saisit ses coordonnées et envoie sa commande ; l'administrateur
se connecte, ajoute ou modifie des produits et fait évoluer le statut des commandes.
L'application fonctionne sur Android, Windows et dans un navigateur.

## Consignes

Demande de l'étudiant, mot pour mot :

> « fais de ce projet une aplication web, android, windows de vente en ligne
> utilise base des donnees mysql, l'application doit etre moderne, un espace
> admin pour ajouter les produit et espace visiteur pour commander, l'admin dois
> se connecter avec un email et mot de passe »

## Architecture

```
base/
  schema.sql          Tables MySQL : admin, categorie, produit, commande,
                      commande_ligne, session_admin (InnoDB, utf8mb4)
  donnees.sql         Compte admin par défaut + 6 produits et 3 catégories
api/
  config.php          Connexion PDO (variables DB_*), aides JSON, auth par jeton
  index.php           Routeur unique de l'API REST
lib/
  main.dart           Point d'entrée : écran de choix (visiteur / admin)
  config.dart         Adresse de l'API, devise et formatage des prix
  theme.dart          Thème Material 3 et palette
  api/api_client.dart Appels HTTP vers l'API (jeton admin, erreurs)
  state/boutique_etat.dart  État partagé : catalogue, panier, session admin
  models/produit.dart       Produit, Categorie
  models/commande.dart      Commande, LigneCommande, statuts
  screens/accueil_visiteur.dart   Catalogue : recherche, catégories, grille
  screens/detail_produit.dart     Fiche produit et choix de quantité
  screens/panier.dart             Panier, formulaire de livraison, envoi
  screens/commande_validee.dart   Confirmation (référence, total, statut)
  screens/admin/connexion_admin.dart    Connexion e-mail + mot de passe
  screens/admin/espace_admin.dart       Produits / Commandes, statuts
  screens/admin/formulaire_produit.dart Ajout et modification d'un produit
  widgets/carte_produit.dart            Carte d'un produit
test/widget_test.dart  Tests : prix, lecture JSON, panier, écran d'entrée
```

### Données

MySQL, base `flutterinscript` (nom imposé par l'application CNDCI sur l'ordinateur).
Les paramètres de connexion viennent des variables `DB_HOST`, `DB_PORT`, `DB_NAME`,
`DB_USER`, `DB_PASSWORD`, posées au lancement ; à défaut l'API cherche une base
`cndci_boutique` sur `127.0.0.1:3306`.

Le prix et le stock ne sont jamais pris dans la requête du visiteur : l'API relit
le produit en base, vérifie le stock, puis crée la commande dans une transaction.

### API (toutes les réponses en JSON)

| Méthode | Route | Accès | Rôle |
|---|---|---|---|
| GET | `/produits` | public | Produits actifs (catalogue) |
| GET | `/produits?tous=1` | admin | Tous les produits |
| GET | `/produits/{id}` | public | Détail d'un produit |
| POST | `/produits` | admin | Créer un produit |
| PUT | `/produits/{id}` | admin | Modifier un produit |
| DELETE | `/produits/{id}` | admin | Supprimer un produit |
| GET | `/categories` | public | Catégories |
| POST | `/commandes` | public | Passer une commande |
| GET | `/commandes` | admin | Liste des commandes |
| GET | `/commandes/{id}` | admin | Détail d'une commande |
| PATCH | `/commandes/{id}` | admin | Changer le statut |
| POST | `/admin/connexion` | — | Connexion (email + mot de passe) |
| POST | `/admin/deconnexion` | admin | Fermer la session |
| GET | `/admin/moi` | admin | Profil connecté |
| GET | `/sante` | public | Test de disponibilité |

Authentification : jeton aléatoire de 64 caractères, stocké dans `session_admin`
(12 h de validité), envoyé par l'en-tête `Authorization: Bearer <jeton>`.
Les mots de passe sont hachés avec `password_hash` (bcrypt).

## Lancer le projet

Le plus simple : dans l'application CNDCI, **Exécuter ▾ › Sur cet ordinateur**.
Elle démarre MariaDB, crée la base, importe `base/*.sql`, installe PHP et les
dépendances, puis lance l'API et l'application.

À la main :

```bash
flutter pub get
flutter build web --release          # version navigateur  -> build/web
flutter build windows --release      # version Windows
flutter build apk --release          # version Android
flutter test                         # tests
```

Démarrer l'API seule (dossier du projet) :

```bash
php -S 0.0.0.0:8000 -t api api/index.php
```

L'application lit l'adresse de l'API dans `Config.apiUrl` (`lib/config.dart`) :
`http://localhost:8000` par défaut, `http://10.0.2.2:8000` depuis l'émulateur Android.
Pour une autre adresse :

```bash
flutter run --dart-define=API_URL=http://192.168.1.20:8000
```

### Compte administrateur par défaut

```
E-mail       : admin@cndci.local
Mot de passe : Admin@2026
```

Il figure dans `base/donnees.sql`, uniquement sous forme de hachage.

## Décisions

- **Flutter + API PHP + MySQL** : un seul code d'interface pour Android, Windows
  et le web ; le téléphone ne se connecte jamais directement à MySQL (ses
  identifiants seraient livrés avec l'application). Le dossier `api/` sert
  d'intermédiaire et c'est lui qui parle à la base.
- **Requêtes préparées PDO** partout, entrées validées, erreurs renvoyées en JSON
  avec un message lisible pour l'utilisateur.
- **Transaction** autour de la création d'une commande : commande, lignes et
  décrément du stock réussissent ou échouent ensemble.
- **Prix recalculé côté serveur** : la commande est refusée si un produit est
  inactif ou si le stock est insuffisant.
- **Jeton de session en base** plutôt qu'un mot de passe mémorisé côté client :
  déconnexion possible et expiration automatique.
- **État unique (`BoutiqueEtat`)** : le catalogue et le panier sont partagés entre
  les écrans, sans dépendance externe de gestion d'état.
- **Images** : simple adresse d'image par produit ; à défaut, un aplat avec
  l'initiale du produit — rien à stocker pour les images.

## Historique

- **27/12/2026** — Demande : transformer l'exemple `main.dart` en application de
  vente en ligne (web, Android, Windows) avec MySQL, un espace admin et un espace
  visiteur. Réalisé : base `schema.sql` / `donnees.sql` (6 tables, compte admin,
  6 produits), API REST PHP complète, application Flutter (choix visiteur/admin,
  catalogue avec recherche et filtres, fiche produit, panier, formulaire de
  commande, confirmation, connexion admin, gestion des produits et des
  commandes), dossiers de plateforme web/windows/android créés, tests écrits et
  analyse `flutter analyze` sans remarque, compilation web réussie, API testée
  sur la base réelle : catalogue, connexion admin, commande (stock 40 → 38),
  création, modification et suppression de produit, refus d'accès sans jeton.

## Reprendre la main

État : l'application, l'API et la base fonctionnent et sont testées.

Points à connaître :

- La base s'appelle `flutterinscript` sur cet ordinateur (nom donné par CNDCI) ;
  les fichiers SQL ne fixent pas de `USE`, c'est l'outil qui choisit la base.
- Sur Android, remplacer `http://10.0.2.2:8000` dans `lib/config.dart` par
  l'adresse de l'ordinateur sur le réseau local (`http://192.168.x.x:8000`) pour
  un téléphone réel ; l'API doit être lancée avec `php -S 0.0.0.0:8000`.
- Le contenu franchement sensible n'existe pas dans le projet : mot de passe
  admin uniquement haché, aucun secret dans le code.
- Pistes possibles : pagination du catalogue si la liste grandit, upload d'image
  depuis l'admin, export CSV des commandes.
