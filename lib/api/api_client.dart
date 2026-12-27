import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/commande.dart';
import '../models/produit.dart';

/// Erreur renvoyée par l'API (message déjà lisible par l'utilisateur).
class ApiException implements Exception {
  ApiException(this.message, {this.code = 0});

  final String message;
  final int code;

  @override
  String toString() => message;
}

/// Client HTTP de l'API Boutique CNDCI.
///
/// Un seul point d'entrée pour tous les appels réseau : l'adresse de l'API
/// (`Config.apiUrl`), le jeton admin et la gestion des erreurs sont centralisés.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;

  /// Jeton de session admin (null si personne n'est connecté).
  String? jeton;

  // ---------------------------------------------------------------------------
  // Requête générique
  // ---------------------------------------------------------------------------

  Future<dynamic> _requete(
    String methode,
    String chemin, {
    Map<String, dynamic>? corps,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('${Config.apiUrl}$chemin').replace(queryParameters: query);
    final entetes = <String, String>{'Accept': 'application/json'};
    if (corps != null) entetes['Content-Type'] = 'application/json';
    if (jeton != null) entetes['Authorization'] = 'Bearer $jeton';

    http.Response reponse;
    try {
      switch (methode) {
        case 'GET':
          reponse = await _http.get(uri, headers: entetes);
          break;
        case 'POST':
          reponse = await _http.post(uri, headers: entetes, body: jsonEncode(corps ?? {}));
          break;
        case 'PUT':
          reponse = await _http.put(uri, headers: entetes, body: jsonEncode(corps ?? {}));
          break;
        case 'PATCH':
          reponse = await _http.patch(uri, headers: entetes, body: jsonEncode(corps ?? {}));
          break;
        case 'DELETE':
          reponse = await _http.delete(uri, headers: entetes);
          break;
        default:
          throw ApiException('Méthode HTTP non gérée : $methode');
      }
    } catch (e) {
      throw ApiException(
        'Impossible de joindre le serveur (${Config.apiUrl}).\n'
        'Vérifiez que la base et l\'API sont démarrées.',
      );
    }

    dynamic contenu;
    try {
      contenu = reponse.body.isEmpty ? null : jsonDecode(utf8.decode(reponse.bodyBytes));
    } catch (_) {
      contenu = null;
    }

    if (reponse.statusCode >= 400) {
      final message = (contenu is Map && contenu['erreur'] != null)
          ? contenu['erreur'].toString()
          : 'Erreur du serveur (${reponse.statusCode}).';
      throw ApiException(message, code: reponse.statusCode);
    }
    return contenu;
  }

  // ---------------------------------------------------------------------------
  // Catalogue
  // ---------------------------------------------------------------------------

  Future<List<Produit>> produits({bool tous = false}) async {
    final data = await _requete('GET', '/produits', query: tous ? {'tous': '1'} : null);
    return (data as List<dynamic>).map((e) => Produit.fromJson(e)).toList();
  }

  Future<List<Categorie>> categories() async {
    final data = await _requete('GET', '/categories');
    return (data as List<dynamic>).map((e) => Categorie.fromJson(e)).toList();
  }

  Future<Produit> creerProduit(Produit p) async {
    final data = await _requete('POST', '/produits', corps: p.toPayload());
    return Produit.fromJson(data);
  }

  Future<Produit> modifierProduit(Produit p) async {
    final data = await _requete('PUT', '/produits/${p.id}', corps: p.toPayload());
    return Produit.fromJson(data);
  }

  Future<void> supprimerProduit(int id) => _requete('DELETE', '/produits/$id');

  // ---------------------------------------------------------------------------
  // Commandes
  // ---------------------------------------------------------------------------

  /// Envoie une commande passée par un visiteur. Renvoie la commande créée.
  Future<Commande> passerCommande({
    required String nomClient,
    required String telephone,
    required String adresse,
    required List<Map<String, int>> lignes,
    String? email,
    String? ville,
    String? note,
  }) async {
    final data = await _requete('POST', '/commandes', corps: {
      'nom_client': nomClient,
      'telephone': telephone,
      'adresse': adresse,
      'email': email ?? '',
      'ville': ville ?? '',
      'note': note ?? '',
      'lignes': lignes.map((l) => {'produit_id': l['produit_id'], 'quantite': l['quantite']}).toList(),
    });
    return Commande.fromJson(data);
  }

  Future<List<Commande>> commandes() async {
    final data = await _requete('GET', '/commandes');
    return (data as List<dynamic>).map((e) => Commande.fromJson(e)).toList();
  }

  Future<Commande> commande(int id) async {
    final data = await _requete('GET', '/commandes/$id');
    return Commande.fromJson(data);
  }

  Future<void> changerStatut(int id, String statut) =>
      _requete('PATCH', '/commandes/$id', corps: {'statut': statut});

  // ---------------------------------------------------------------------------
  // Espace admin
  // ---------------------------------------------------------------------------

  /// Connexion admin : email + mot de passe. Stocke le jeton de session.
  Future<Map<String, dynamic>> connexion(String email, String motDePasse) async {
    final data = await _requete('POST', '/admin/connexion', corps: {
      'email': email,
      'mot_de_passe': motDePasse,
    });
    jeton = data['jeton'] as String;
    return data['admin'] as Map<String, dynamic>;
  }

  Future<void> deconnexion() async {
    try {
      await _requete('POST', '/admin/deconnexion');
    } finally {
      jeton = null;
    }
  }

  Future<Map<String, dynamic>> moi() async => await _requete('GET', '/admin/moi');
}
