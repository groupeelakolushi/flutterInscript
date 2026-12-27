/// Statuts possibles d'une commande (mêmes valeurs que l'ENUM MySQL).
const List<String> statutsCommande = [
  'en_attente',
  'en_preparation',
  'expediee',
  'livree',
  'annulee',
];

/// Libellé lisible d'un statut.
String libelleStatut(String statut) {
  switch (statut) {
    case 'en_attente':
      return 'En attente';
    case 'en_preparation':
      return 'En préparation';
    case 'expediee':
      return 'Expédiée';
    case 'livree':
      return 'Livrée';
    case 'annulee':
      return 'Annulée';
    default:
      return statut;
  }
}

/// Une ligne de commande (produit + quantité achetée).
class LigneCommande {
  const LigneCommande({
    required this.nomProduit,
    required this.prixUnitaire,
    required this.quantite,
    this.produitId,
  });

  final int? produitId;
  final String nomProduit;
  final double prixUnitaire;
  final int quantite;

  double get sousTotal => prixUnitaire * quantite;

  factory LigneCommande.fromJson(Map<String, dynamic> json) => LigneCommande(
        produitId: (json['produit_id'] as num?)?.toInt(),
        nomProduit: (json['nom_produit'] ?? '') as String,
        prixUnitaire: (json['prix_unitaire'] as num?)?.toDouble() ?? 0,
        quantite: (json['quantite'] as num?)?.toInt() ?? 0,
      );
}

/// Une commande passée par un visiteur.
class Commande {
  const Commande({
    required this.id,
    required this.reference,
    required this.nomClient,
    required this.telephone,
    required this.adresse,
    required this.total,
    required this.statut,
    required this.creeLe,
    this.email,
    this.ville,
    this.note,
    this.nbArticles = 0,
    this.lignes = const [],
  });

  final int id;
  final String reference;
  final String nomClient;
  final String telephone;
  final String adresse;
  final double total;
  final String statut;
  final String creeLe;
  final String? email;
  final String? ville;
  final String? note;
  final int nbArticles;
  final List<LigneCommande> lignes;

  factory Commande.fromJson(Map<String, dynamic> json) => Commande(
        id: (json['id'] as num).toInt(),
        reference: (json['reference'] ?? '') as String,
        nomClient: (json['nom_client'] ?? '') as String,
        telephone: (json['telephone'] ?? '') as String,
        adresse: (json['adresse'] ?? '') as String,
        total: (json['total'] as num?)?.toDouble() ?? 0,
        statut: (json['statut'] ?? 'en_attente') as String,
        creeLe: (json['cree_le'] ?? '') as String,
        email: json['email'] as String?,
        ville: json['ville'] as String?,
        note: json['note'] as String?,
        nbArticles: (json['nb_articles'] as num?)?.toInt() ?? 0,
        lignes: (json['lignes'] as List<dynamic>? ?? const [])
            .map((e) => LigneCommande.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
