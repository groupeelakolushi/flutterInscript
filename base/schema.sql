-- ============================================================
--  Boutique en ligne CNDCI — schéma de la base MySQL / MariaDB
--  Importé automatiquement par « Exécuter ▾ › Sur cet ordinateur »
-- ============================================================

SET NAMES utf8mb4;

-- ------------------------------------------------------------
-- Comptes administrateurs (accès à l'espace admin)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS admin (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  email         VARCHAR(190) NOT NULL,
  mot_de_passe  VARCHAR(255) NOT NULL,          -- hachage bcrypt (password_hash)
  nom           VARCHAR(120) NOT NULL DEFAULT 'Administrateur',
  cree_le       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_admin_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Catalogue
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS categorie (
  id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nom   VARCHAR(120) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_categorie_nom (nom)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS produit (
  id            INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  nom           VARCHAR(160)  NOT NULL,
  description   TEXT          NULL,
  prix          DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  stock         INT           NOT NULL DEFAULT 0,
  image_url     VARCHAR(500)  NULL,
  categorie_id  INT UNSIGNED  NULL,
  actif         TINYINT(1)    NOT NULL DEFAULT 1,
  cree_le       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  maj_le        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_produit_categorie (categorie_id),
  KEY idx_produit_actif (actif),
  CONSTRAINT fk_produit_categorie FOREIGN KEY (categorie_id)
    REFERENCES categorie (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Commandes des visiteurs
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS commande (
  id               INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  reference        VARCHAR(24)   NOT NULL,          -- ex. CMD-20261227-A1B2C3
  nom_client       VARCHAR(160)  NOT NULL,
  telephone        VARCHAR(40)   NOT NULL,
  email            VARCHAR(190)  NULL,
  adresse          VARCHAR(255)  NOT NULL,
  ville            VARCHAR(120)  NULL,
  note             VARCHAR(500)  NULL,
  total            DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  statut           ENUM('en_attente','en_preparation','expediee','livree','annulee')
                   NOT NULL DEFAULT 'en_attente',
  cree_le          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_commande_reference (reference),
  KEY idx_commande_statut (statut),
  KEY idx_commande_date (cree_le)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS commande_ligne (
  id             INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  commande_id    INT UNSIGNED  NOT NULL,
  produit_id     INT UNSIGNED  NULL,
  nom_produit    VARCHAR(160)  NOT NULL,           -- copie du nom au moment de l'achat
  prix_unitaire  DECIMAL(12,2) NOT NULL,
  quantite       INT UNSIGNED  NOT NULL,
  PRIMARY KEY (id),
  KEY idx_ligne_commande (commande_id),
  KEY idx_ligne_produit (produit_id),
  CONSTRAINT fk_ligne_commande FOREIGN KEY (commande_id)
    REFERENCES commande (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ligne_produit FOREIGN KEY (produit_id)
    REFERENCES produit (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Jetons de session de l'espace admin
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS session_admin (
  jeton       CHAR(64)  NOT NULL,
  admin_id    INT UNSIGNED NOT NULL,
  expire_le   DATETIME  NOT NULL,
  cree_le     DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (jeton),
  KEY idx_session_admin (admin_id),
  CONSTRAINT fk_session_admin FOREIGN KEY (admin_id)
    REFERENCES admin (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
