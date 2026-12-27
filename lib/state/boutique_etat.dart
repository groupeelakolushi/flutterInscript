import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/produit.dart';

/// Élément du panier : un produit et sa quantité.
class LignePanier {
  LignePanier(this.produit, this.quantite);

  final Produit produit;
  int quantite;

  double get sousTotal => produit.prix * quantite;
}

/// État partagé de l'application : catalogue, panier et session admin.
class BoutiqueEtat extends ChangeNotifier {
  BoutiqueEtat(this.api);

  final ApiClient api;

  // --- Catalogue ------------------------------------------------------------
  List<Produit> _produits = [];
  List<Categorie> _categories = [];
  bool _chargement = false;
  String? _erreur;
  String _recherche = '';
  int? _categorieFiltre;

  List<Produit> get produits => _produits;
  List<Categorie> get categories => _categories;
  bool get chargement => _chargement;
  String? get erreur => _erreur;
  String get recherche => _recherche;
  int? get categorieFiltre => _categorieFiltre;

  /// Produits visibles : filtrés par recherche et par catégorie.
  List<Produit> get produitsFiltres {
    final q = _recherche.trim().toLowerCase();
    return _produits.where((p) {
      if (_categorieFiltre != null && p.categorieId != _categorieFiltre) return false;
      if (q.isEmpty) return true;
      return p.nom.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
    }).toList();
  }

  // --- Panier ---------------------------------------------------------------
  final Map<int, LignePanier> _panier = {};

  List<LignePanier> get panier => _panier.values.toList();
  int get nbArticles => _panier.values.fold(0, (s, l) => s + l.quantite);
  double get totalPanier => _panier.values.fold(0.0, (s, l) => s + l.sousTotal);

  // --- Session admin --------------------------------------------------------
  Map<String, dynamic>? _admin;

  Map<String, dynamic>? get admin => _admin;
  bool get estConnecte => _admin != null;

  // ---------------------------------------------------------------------------
  // Chargement du catalogue
  // ---------------------------------------------------------------------------

  /// Charge (ou recharge) le catalogue depuis l'API.
  /// [tous] = true demande aussi les produits désactivés (réservé à l'admin).
  Future<void> chargerCatalogue({bool tous = false}) async {
    _chargement = true;
    _erreur = null;
    notifyListeners();
    try {
      final resultats = await Future.wait([
        api.produits(tous: tous),
        api.categories(),
      ]);
      _produits = resultats[0] as List<Produit>;
      _categories = resultats[1] as List<Categorie>;
    } on ApiException catch (e) {
      _erreur = e.message;
    } catch (_) {
      _erreur = 'Erreur inattendue lors du chargement du catalogue.';
    } finally {
      _chargement = false;
      notifyListeners();
    }
  }

  void definirRecherche(String valeur) {
    _recherche = valeur;
    notifyListeners();
  }

  void definirCategorie(int? id) {
    _categorieFiltre = id;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Panier
  // ---------------------------------------------------------------------------

  /// Ajoute un produit au panier en respectant le stock disponible.
  /// Renvoie false si le stock est déjà atteint.
  bool ajouterAuPanier(Produit produit, {int quantite = 1}) {
    final ligne = _panier[produit.id];
    final nouvelleQte = (ligne?.quantite ?? 0) + quantite;
    if (nouvelleQte > produit.stock) return false;
    if (ligne == null) {
      _panier[produit.id] = LignePanier(produit, quantite);
    } else {
      ligne.quantite = nouvelleQte;
    }
    notifyListeners();
    return true;
  }

  void retirerDuPanier(int produitId) {
    _panier.remove(produitId);
    notifyListeners();
  }

  /// Change la quantité d'une ligne ; retire la ligne si la quantité tombe à 0.
  void definirQuantite(int produitId, int quantite) {
    final ligne = _panier[produitId];
    if (ligne == null) return;
    if (quantite <= 0) {
      _panier.remove(produitId);
    } else {
      ligne.quantite =
          quantite > ligne.produit.stock ? ligne.produit.stock : quantite;
    }
    notifyListeners();
  }

  void viderPanier() {
    _panier.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Admin
  // ---------------------------------------------------------------------------

  /// Connexion de l'administrateur : lève une [ApiException] en cas d'échec
  /// (le message est déjà rédigé par l'API).
  Future<void> connexionAdmin(String email, String motDePasse) async {
    _admin = await api.connexion(email, motDePasse);
    notifyListeners();
  }

  Future<void> deconnexionAdmin() async {
    try {
      await api.deconnexion();
    } catch (_) {
      // Serveur injoignable : on ferme quand même la session locale.
      api.jeton = null;
    }
    _admin = null;
    notifyListeners();
  }

  Future<void> ajouterProduit(Produit p) async {
    final cree = await api.creerProduit(p);
    _produits = [cree, ..._produits];
    notifyListeners();
  }

  Future<void> modifierProduit(Produit p) async {
    final maj = await api.modifierProduit(p);
    _produits = _produits.map((e) => e.id == maj.id ? maj : e).toList();
    notifyListeners();
  }

  Future<void> supprimerProduit(int id) async {
    await api.supprimerProduit(id);
    _produits = _produits.where((e) => e.id != id).toList();
    _panier.remove(id);
    notifyListeners();
  }
}
