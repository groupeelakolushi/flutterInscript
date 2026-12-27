-- ============================================================
--  Boutique en ligne CNDCI — données d'exemple
--  Compte admin par défaut : admin@cndci.local / Admin@2026
--  (les données existantes ne sont pas écrasées à l'import)
-- ============================================================

SET NAMES utf8mb4;

-- Le hachage correspond au mot de passe Admin@2026
INSERT IGNORE INTO admin (email, mot_de_passe, nom) VALUES
  ('admin@cndci.local',
   '$2y$10$OF//V5teDYF0fhADBsKzO.mbz61p8.XqTUwE1xyWwUwm4AB5QqZL2',
   'Administrateur CNDCI');

INSERT IGNORE INTO categorie (id, nom) VALUES
  (1, 'Informatique'),
  (2, 'Accessoires'),
  (3, 'Abonnement');

INSERT IGNORE INTO produit (id, nom, description, prix, stock, image_url, categorie_id, actif) VALUES
  (1, 'Ordinateur portable 14 pouces', '8 Go de RAM, 512 Go SSD, idéal bureautique et études.', 75000, 12, NULL, 1, 1),
  (2, 'Clavier mécanique compact', 'Clavier mécanique 75 % rétroéclairé, connexion USB-C.', 18500, 25, NULL, 2, 1),
  (3, 'Souris sans fil ergonomique', 'Souris silencieuse, 6 boutons, autonomie 60 jours.', 6500, 40, NULL, 2, 1),
  (4, 'Écran 24 pouces Full HD', 'Dalle IPS 75 Hz, HDMI et DisplayPort.', 42000, 8, NULL, 1, 1),
  (5, 'Casque micro USB', 'Casque stéréo avec micro orientable, pour visioconférence.', 9500, 18, NULL, 2, 1),
  (6, 'Installation imprimante à domicile', 'Prestation d’un technicien : prise en charge complète sur site.', 12000, 99, NULL, 3, 1);
