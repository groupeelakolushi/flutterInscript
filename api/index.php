<?php
/**
 * Point d'entrée unique de l'API Boutique CNDCI.
 *
 * Routes (toutes renvoient du JSON) :
 *   GET    /api/produits            catalogue public (produits actifs)
 *   GET    /api/produits?tous=1     catalogue complet (admin requis)
 *   GET    /api/produits/{id}       détail d'un produit
 *   POST   /api/produits            créer un produit            (admin)
 *   PUT    /api/produits/{id}       modifier un produit         (admin)
 *   DELETE /api/produits/{id}       supprimer un produit        (admin)
 *   GET    /api/categories          liste des catégories
 *   POST   /api/commandes           passer une commande (visiteur)
 *   GET    /api/commandes           liste des commandes         (admin)
 *   GET    /api/commandes/{id}      détail d'une commande       (admin)
 *   PATCH  /api/commandes/{id}      changer le statut           (admin)
 *   POST   /api/admin/connexion     connexion admin (email + mot de passe)
 *   POST   /api/admin/deconnexion   fermer la session
 *   GET    /api/admin/moi           profil de l'admin connecté
 *   GET    /api/sante               test de disponibilité (sans base)
 */

declare(strict_types=1);

require __DIR__ . '/config.php';

// --- Aides métier -----------------------------------------------------------

/** Renvoie le produit normalisé sous forme de tableau JSON. */
function produit_json(array $ligne): array
{
    return [
        'id'          => (int) $ligne['id'],
        'nom'         => (string) $ligne['nom'],
        'description' => (string) ($ligne['description'] ?? ''),
        'prix'        => (float) $ligne['prix'],
        'stock'       => (int) $ligne['stock'],
        'image_url'   => $ligne['image_url'] !== null ? (string) $ligne['image_url'] : null,
        'categorie_id' => $ligne['categorie_id'] !== null ? (int) $ligne['categorie_id'] : null,
        'actif'       => (bool) $ligne['actif'],
    ];
}

/** Valide et normalise les champs d'un produit envoyés par l'admin. */
function lire_produit(array $d): array
{
    $nom = texte($d['nom'] ?? '', 160);
    if ($nom === '') {
        erreur(422, 'Le nom du produit est obligatoire.');
    }

    $prix = filter_var($d['prix'] ?? null, FILTER_VALIDATE_FLOAT);
    if ($prix === false || $prix < 0) {
        erreur(422, 'Le prix doit être un nombre positif ou nul.');
    }

    $stock = filter_var($d['stock'] ?? 0, FILTER_VALIDATE_INT);
    if ($stock === false || $stock < 0) {
        erreur(422, 'Le stock doit être un entier positif ou nul.');
    }

    $categorie = $d['categorie_id'] ?? null;
    $categorie = ($categorie === null || $categorie === '' || (int) $categorie === 0)
        ? null : (int) $categorie;

    $image = texte($d['image_url'] ?? '', 500);

    return [
        'nom'          => $nom,
        'description'  => texte($d['description'] ?? '', 4000),
        'prix'         => round((float) $prix, 2),
        'stock'        => (int) $stock,
        'image_url'    => $image === '' ? null : $image,
        'categorie_id' => $categorie,
        'actif'        => !empty($d['actif']) ? 1 : 0,
    ];
}

/** Récupère un produit ou renvoie 404. */
function produit_existant(int $id): array
{
    $stmt = db()->prepare('SELECT * FROM produit WHERE id = ?');
    $stmt->execute([$id]);
    $p = $stmt->fetch();
    if (!$p) {
        erreur(404, 'Produit introuvable.');
    }
    return $p;
}

// --- Routage ----------------------------------------------------------------

$chemin = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
// On accepte /api/... aussi bien que /... selon la façon dont le serveur est lancé.
$chemin = preg_replace('#^/api(?=/|$)#', '', $chemin) ?: '/';
// Le serveur intégré de PHP peut préfixer le chemin par index.php.
$chemin = preg_replace('#^/index\.php(?=/|$)#', '', $chemin) ?: '/';
$segments = array_values(array_filter(explode('/', trim($chemin, '/')), fn($s) => $s !== ''));
$ressource = $segments[0] ?? '';
$id        = isset($segments[1]) && ctype_digit($segments[1]) ? (int) $segments[1] : null;

try {
    switch ($ressource) {

        // ------------------------------------------------------------------
        case 'sante':
            repondre(200, ['statut' => 'ok', 'date' => date('c')]);
            break;

        // ------------------------------------------------------------------
        case 'categories':
            methode(['GET']);
            $lignes = db()->query('SELECT id, nom FROM categorie ORDER BY nom')->fetchAll();
            repondre(200, array_map(
                fn($c) => ['id' => (int) $c['id'], 'nom' => (string) $c['nom']],
                $lignes
            ));
            break;

        // ------------------------------------------------------------------
        case 'produits':
            $m = methode(['GET', 'POST', 'PUT', 'DELETE']);

            if ($m === 'GET' && $id === null) {
                // Catalogue : produits actifs ; ?tous=1 exige un admin (voir la fiche).
                $tous = ($_GET['tous'] ?? '') === '1';
                if ($tous) {
                    exiger_admin();
                    $lignes = db()->query(
                        'SELECT p.*, c.nom AS categorie_nom
                           FROM produit p
                           LEFT JOIN categorie c ON c.id = p.categorie_id
                          ORDER BY p.id DESC'
                    )->fetchAll();
                } else {
                    $lignes = db()->query(
                        'SELECT p.*, c.nom AS categorie_nom
                           FROM produit p
                           LEFT JOIN categorie c ON c.id = p.categorie_id
                          WHERE p.actif = 1
                          ORDER BY p.id DESC'
                    )->fetchAll();
                }
                repondre(200, array_map(fn($l) => produit_json($l) + [
                    'categorie_nom' => $l['categorie_nom'] !== null ? (string) $l['categorie_nom'] : null,
                ], $lignes));
            }

            if ($m === 'GET' && $id !== null) {
                $p = produit_existant($id);
                repondre(200, produit_json($p));
            }

            // POST : création
            if ($m === 'POST') {
                exiger_admin();
                $p = lire_produit(corps_json());
                $stmt = db()->prepare(
                    'INSERT INTO produit (nom, description, prix, stock, image_url, categorie_id, actif)
                     VALUES (:nom, :description, :prix, :stock, :image_url, :categorie_id, :actif)'
                );
                $stmt->execute($p);
                $cree = produit_existant((int) db()->lastInsertId());
                repondre(201, produit_json($cree));
            }

            // PUT : modification d'un produit
            if ($m === 'PUT' && $id !== null) {
                exiger_admin();
                produit_existant($id);
                $p = lire_produit(corps_json());
                $stmt = db()->prepare(
                    'UPDATE produit
                        SET nom = :nom, description = :description, prix = :prix, stock = :stock,
                            image_url = :image_url, categorie_id = :categorie_id, actif = :actif
                      WHERE id = :id'
                );
                $stmt->execute($p + ['id' => $id]);
                repondre(200, produit_json(produit_existant($id)));
            }

            // DELETE : suppression d'un produit
            if ($m === 'DELETE' && $id !== null) {
                exiger_admin();
                produit_existant($id);
                $stmt = db()->prepare('DELETE FROM produit WHERE id = ?');
                $stmt->execute([$id]);
                repondre(200, ['ok' => true, 'id' => $id]);
            }
            break;

        // ------------------------------------------------------------------
        case 'commandes':
            $m = methode(['GET', 'POST', 'PATCH']);

            // POST : une commande passée par un visiteur (aucune authentification)
            if ($m === 'POST') {
                $d = corps_json();

                $nom       = texte($d['nom_client'] ?? '', 160);
                $telephone = texte($d['telephone'] ?? '', 40);
                $adresse   = texte($d['adresse'] ?? '', 255);
                $email     = texte($d['email'] ?? '', 190);
                $ville     = texte($d['ville'] ?? '', 120);
                $note      = texte($d['note'] ?? '', 500);
                $lignes    = $d['lignes'] ?? [];

                if ($nom === '' || $telephone === '' || $adresse === '') {
                    erreur(422, 'Nom, téléphone et adresse de livraison sont obligatoires.');
                }
                if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
                    erreur(422, 'L\'adresse e-mail saisie n\'est pas valide.');
                }
                if (!is_array($lignes) || count($lignes) === 0) {
                    erreur(422, 'Votre panier est vide.');
                }

                // On recharge les produits en base : le prix ne vient JAMAIS du client.
                $ids = array_values(array_unique(array_map(
                    fn($l) => (int) ($l['produit_id'] ?? 0),
                    $lignes
                )));
                if (count($ids) === 0 || in_array(0, $ids, true)) {
                    erreur(422, 'Référence de produit invalide dans le panier.');
                }

                $pdo  = db();
                $qIn  = implode(',', array_fill(0, count($ids), '?'));
                $stmt = $pdo->prepare("SELECT id, nom, prix, stock FROM produit WHERE id IN ($qIn) AND actif = 1");
                $stmt->execute($ids);
                $catalogue = [];
                foreach ($stmt->fetchAll() as $p) {
                    $catalogue[(int) $p['id']] = $p;
                }

                $total  = 0.0;
                $detail = [];
                foreach ($lignes as $l) {
                    $pid = (int) ($l['produit_id'] ?? 0);
                    $qte = (int) ($l['quantite'] ?? 0);
                    if (!isset($catalogue[$pid])) {
                        erreur(422, 'Un produit du panier n\'est plus disponible.');
                    }
                    if ($qte < 1) {
                        erreur(422, 'La quantité doit être au moins égale à 1.');
                    }
                    if ($qte > (int) $catalogue[$pid]['stock']) {
                        erreur(422, sprintf(
                            'Stock insuffisant pour « %s » (%d disponible).',
                            $catalogue[$pid]['nom'],
                            (int) $catalogue[$pid]['stock']
                        ));
                    }
                    $prix = (float) $catalogue[$pid]['prix'];
                    $total += $prix * $qte;
                    $detail[] = [
                        'produit_id'    => $pid,
                        'nom_produit'   => (string) $catalogue[$pid]['nom'],
                        'prix_unitaire' => $prix,
                        'quantite'      => $qte,
                    ];
                }

                // Transaction : commande + lignes + décrément du stock.
                $pdo->beginTransaction();
                try {
                    $reference = 'CMD-' . date('Ymd') . '-' . strtoupper(bin2hex(random_bytes(3)));

                    $insCmd = $pdo->prepare(
                        'INSERT INTO commande
                            (reference, nom_client, telephone, email, adresse, ville, note, total, statut)
                         VALUES (:reference, :nom_client, :telephone, :email, :adresse, :ville, :note, :total, :statut)'
                    );
                    $insCmd->execute([
                        'reference'  => $reference,
                        'nom_client' => $nom,
                        'telephone'  => $telephone,
                        'email'      => $email === '' ? null : $email,
                        'adresse'    => $adresse,
                        'ville'      => $ville === '' ? null : $ville,
                        'note'       => $note === '' ? null : $note,
                        'total'      => round($total, 2),
                        'statut'     => 'en_attente',
                    ]);
                    $commandeId = (int) $pdo->lastInsertId();

                    $insLigne = $pdo->prepare(
                        'INSERT INTO commande_ligne (commande_id, produit_id, nom_produit, prix_unitaire, quantite)
                         VALUES (?, ?, ?, ?, ?)'
                    );
                    $majStock = $pdo->prepare(
                        'UPDATE produit SET stock = stock - ? WHERE id = ? AND stock >= ?'
                    );
                    foreach ($detail as $l) {
                        $insLigne->execute([
                            $commandeId,
                            $l['produit_id'],
                            $l['nom_produit'],
                            $l['prix_unitaire'],
                            $l['quantite'],
                        ]);
                        $majStock->execute([$l['quantite'], $l['produit_id'], $l['quantite']]);
                        if ($majStock->rowCount() === 0) {
                            throw new RuntimeException('Stock modifié pendant la commande, merci de réessayer.');
                        }
                    }

                    $pdo->commit();
                } catch (Throwable $e) {
                    $pdo->rollBack();
                    throw $e;
                }

                repondre(201, [
                    'id'        => $commandeId,
                    'reference' => $reference,
                    'total'     => round($total, 2),
                    'statut'    => 'en_attente',
                ]);
            }

            // GET : liste des commandes (admin)
            if ($m === 'GET' && $id === null) {
                exiger_admin();
                $lignes = db()->query(
                    'SELECT c.*, (SELECT COUNT(*) FROM commande_ligne l WHERE l.commande_id = c.id) AS nb_articles
                       FROM commande c
                      ORDER BY c.cree_le DESC'
                )->fetchAll();
                repondre(200, array_map(fn($c) => [
                    'id'          => (int) $c['id'],
                    'reference'   => (string) $c['reference'],
                    'nom_client'  => (string) $c['nom_client'],
                    'telephone'   => (string) $c['telephone'],
                    'email'       => $c['email'] !== null ? (string) $c['email'] : null,
                    'adresse'     => (string) $c['adresse'],
                    'ville'       => $c['ville'] !== null ? (string) $c['ville'] : null,
                    'note'        => $c['note'] !== null ? (string) $c['note'] : null,
                    'total'       => (float) $c['total'],
                    'statut'      => (string) $c['statut'],
                    'nb_articles' => (int) $c['nb_articles'],
                    'cree_le'     => (string) $c['cree_le'],
                ], $lignes));
            }

            // GET : détail d'une commande (admin)
            if ($m === 'GET' && $id !== null) {
                exiger_admin();
                $stmt = db()->prepare('SELECT * FROM commande WHERE id = ?');
                $stmt->execute([$id]);
                $c = $stmt->fetch();
                if (!$c) {
                    erreur(404, 'Commande introuvable.');
                }
                $stmt = db()->prepare(
                    'SELECT produit_id, nom_produit, prix_unitaire, quantite
                       FROM commande_ligne WHERE commande_id = ? ORDER BY id'
                );
                $stmt->execute([$id]);
                $lignes = $stmt->fetchAll();
                repondre(200, [
                    'id'         => (int) $c['id'],
                    'reference'  => (string) $c['reference'],
                    'nom_client' => (string) $c['nom_client'],
                    'telephone'  => (string) $c['telephone'],
                    'email'      => $c['email'] !== null ? (string) $c['email'] : null,
                    'adresse'    => (string) $c['adresse'],
                    'ville'      => $c['ville'] !== null ? (string) $c['ville'] : null,
                    'note'       => $c['note'] !== null ? (string) $c['note'] : null,
                    'total'      => (float) $c['total'],
                    'statut'     => (string) $c['statut'],
                    'cree_le'    => (string) $c['cree_le'],
                    'lignes'     => array_map(fn($l) => [
                        'produit_id'    => $l['produit_id'] !== null ? (int) $l['produit_id'] : null,
                        'nom_produit'   => (string) $l['nom_produit'],
                        'prix_unitaire' => (float) $l['prix_unitaire'],
                        'quantite'      => (int) $l['quantite'],
                    ], $lignes),
                ]);
            }

            // PATCH : changement de statut (admin)
            if ($m === 'PATCH' && $id !== null) {
                exiger_admin();
                $statuts = ['en_attente', 'en_preparation', 'expediee', 'livree', 'annulee'];
                $statut  = texte(corps_json()['statut'] ?? '', 40);
                if (!in_array($statut, $statuts, true)) {
                    erreur(422, 'Statut invalide.');
                }
                $stmt = db()->prepare('UPDATE commande SET statut = ? WHERE id = ?');
                $stmt->execute([$statut, $id]);
                if ($stmt->rowCount() === 0) {
                    erreur(404, 'Commande introuvable.');
                }
                repondre(200, ['id' => $id, 'statut' => $statut]);
            }
            break;

        // ------------------------------------------------------------------
        case 'admin':
            $action = $segments[1] ?? '';

            // POST /api/admin/connexion — email + mot de passe
            if ($action === 'connexion') {
                methode(['POST']);
                $d      = corps_json();
                $email  = strtolower(texte($d['email'] ?? '', 190));
                $pass   = (string) ($d['mot_de_passe'] ?? '');

                if ($email === '' || $pass === '') {
                    erreur(422, 'E-mail et mot de passe sont obligatoires.');
                }

                $stmt = db()->prepare('SELECT id, email, nom, mot_de_passe FROM admin WHERE email = ?');
                $stmt->execute([$email]);
                $admin = $stmt->fetch();

                // Message unique : ne pas révéler si l'e-mail existe.
                if (!$admin || !password_verify($pass, (string) $admin['mot_de_passe'])) {
                    usleep(300000); // ralentit les essais en boucle
                    erreur(401, 'E-mail ou mot de passe incorrect.');
                }

                // Purge des sessions expirées, puis création d'un jeton aléatoire.
                db()->exec('DELETE FROM session_admin WHERE expire_le <= NOW()');
                $jeton = bin2hex(random_bytes(32));
                $stmt  = db()->prepare(
                    'INSERT INTO session_admin (jeton, admin_id, expire_le)
                     VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ? HOUR))'
                );
                $stmt->execute([$jeton, (int) $admin['id'], SESSION_HEURES]);

                repondre(200, [
                    'jeton'      => $jeton,
                    'expire_dans' => SESSION_HEURES * 3600,
                    'admin'      => [
                        'id'    => (int) $admin['id'],
                        'email' => (string) $admin['email'],
                        'nom'   => (string) $admin['nom'],
                    ],
                ]);
            }

            // POST /api/admin/deconnexion
            if ($action === 'deconnexion') {
                methode(['POST']);
                $entete = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
                if (preg_match('/^Bearer\s+([a-f0-9]{64})$/i', $entete, $m) === 1) {
                    $stmt = db()->prepare('DELETE FROM session_admin WHERE jeton = ?');
                    $stmt->execute([strtolower($m[1])]);
                }
                repondre(200, ['ok' => true]);
            }

            // GET /api/admin/moi
            if ($action === 'moi') {
                methode(['GET']);
                repondre(200, exiger_admin());
            }
            break;
    }

    erreur(404, 'Route inconnue.');
} catch (PDOException $e) {
    // Erreur base : on renvoie un message lisible sans déverser la requête SQL.
    error_log('[API CNDCI] ' . $e->getMessage());
    erreur(500, 'Erreur de la base de données. Réessayez dans un instant.');
} catch (Throwable $e) {
    error_log('[API CNDCI] ' . $e->getMessage());
    erreur(500, $e->getMessage() !== '' ? $e->getMessage() : 'Erreur inattendue du serveur.');
}
