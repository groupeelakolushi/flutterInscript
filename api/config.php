<?php
/**
 * Configuration commune de l'API Boutique CNDCI.
 *
 * Les paramètres viennent des variables d'environnement posées par
 * l'application CNDCI (DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD).
 * À défaut, on retombe sur une base locale classique (127.0.0.1:3306).
 */

declare(strict_types=1);

// --- En-têtes communs -------------------------------------------------------
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Cache-Control: no-store');

// Requête CORS de pré-vérification : on répond et on s'arrête.
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// --- Constantes de configuration -------------------------------------------
define('DB_HOST', getenv('DB_HOST') ?: '127.0.0.1');
define('DB_PORT', getenv('DB_PORT') ?: '3306');
define('DB_NAME', getenv('DB_NAME') ?: 'cndci_boutique');
define('DB_USER', getenv('DB_USER') ?: 'root');
define('DB_PASS', getenv('DB_PASSWORD') !== false ? getenv('DB_PASSWORD') : '');

/** Durée de vie d'un jeton de session admin, en heures. */
define('SESSION_HEURES', 12);

/**
 * Connexion PDO partagée (une seule par requête).
 *
 * @return PDO
 */
function db(): PDO
{
    static $pdo = null;
    if ($pdo instanceof PDO) {
        return $pdo;
    }

    $dsn = sprintf(
        'mysql:host=%s;port=%s;dbname=%s;charset=utf8mb4',
        DB_HOST,
        DB_PORT,
        DB_NAME
    );

    try {
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]);
    } catch (PDOException $e) {
        erreur(503, 'Impossible de joindre la base de données. Vérifiez qu\'elle est démarrée '
            . 'et que les variables DB_HOST / DB_NAME / DB_USER sont correctes.');
    }

    return $pdo;
}

// --- Aides de réponse -------------------------------------------------------

/** Renvoie une réponse JSON et termine la requête. */
function repondre(int $code, $donnees): void
{
    http_response_code($code);
    echo json_encode($donnees, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

/** Renvoie une erreur JSON normalisée : { "erreur": "..." }. */
function erreur(int $code, string $message): void
{
    repondre($code, ['erreur' => $message]);
}

/** Lit et décode le corps JSON de la requête (tableau associatif). */
function corps_json(): array
{
    $brut = file_get_contents('php://input');
    if ($brut === false || trim($brut) === '') {
        return [];
    }
    $donnees = json_decode($brut, true);
    return is_array($donnees) ? $donnees : [];
}

/** Nettoie une chaîne de caractères venant du client. */
function texte($valeur, int $max = 255): string
{
    return trim(mb_substr((string) ($valeur ?? ''), 0, $max));
}

/** Vérifie la méthode HTTP et renvoie 405 sinon. */
function methode(array $autorisees): string
{
    $m = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
    if (!in_array($m, $autorisees, true)) {
        erreur(405, 'Méthode non autorisée.');
    }
    return $m;
}

// --- Authentification admin -------------------------------------------------

/**
 * Exige un jeton de session admin valide (en-tête Authorization: Bearer ...).
 *
 * @return array{id:int,email:string,nom:string}
 */
function exiger_admin(): array
{
    $entete = $_SERVER['HTTP_AUTHORIZATION']
        ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
        ?? '';
    if (preg_match('/^Bearer\s+([a-f0-9]{64})$/i', $entete, $m) !== 1) {
        erreur(401, 'Authentification requise.');
    }

    $stmt = db()->prepare(
        'SELECT a.id, a.email, a.nom
           FROM session_admin s
           JOIN admin a ON a.id = s.admin_id
          WHERE s.jeton = ? AND s.expire_le > NOW()'
    );
    $stmt->execute([strtolower($m[1])]);
    $admin = $stmt->fetch();

    if (!$admin) {
        erreur(401, 'Session expirée ou invalide. Reconnectez-vous.');
    }

    return [
        'id'    => (int) $admin['id'],
        'email' => (string) $admin['email'],
        'nom'   => (string) $admin['nom'],
    ];
}
