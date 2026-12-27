/// Un produit du catalogue.
class Produit {
  const Produit({
    required this.id,
    required this.nom,
    required this.description,
    required this.prix,
    required this.stock,
    this.imageUrl,
    this.categorieId,
    this.categorieNom,
    this.actif = true,
  });

  final int id;
  final String nom;
  final String description;
  final double prix;
  final int stock;
  final String? imageUrl;
  final int? categorieId;
  final String? categorieNom;
  final bool actif;

  bool get enStock => stock > 0;

  /// Construit un produit depuis la réponse JSON de l'API.
  factory Produit.fromJson(Map<String, dynamic> json) => Produit(
        id: (json['id'] as num).toInt(),
        nom: (json['nom'] ?? '') as String,
        description: (json['description'] ?? '') as String,
        prix: (json['prix'] as num?)?.toDouble() ?? 0,
        stock: (json['stock'] as num?)?.toInt() ?? 0,
        imageUrl: json['image_url'] as String?,
        categorieId: (json['categorie_id'] as num?)?.toInt(),
        categorieNom: json['categorie_nom'] as String?,
        actif: json['actif'] == true || json['actif'] == 1,
      );

  /// Corps envoyé à l'API pour créer ou modifier le produit.
  Map<String, dynamic> toPayload() => {
        'nom': nom,
        'description': description,
        'prix': prix,
        'stock': stock,
        'image_url': imageUrl ?? '',
        'categorie_id': categorieId,
        'actif': actif,
      };

  Produit copyWith({
    int? id,
    String? nom,
    String? description,
    double? prix,
    int? stock,
    String? imageUrl,
    int? categorieId,
    String? categorieNom,
    bool? actif,
  }) =>
      Produit(
        id: id ?? this.id,
        nom: nom ?? this.nom,
        description: description ?? this.description,
        prix: prix ?? this.prix,
        stock: stock ?? this.stock,
        imageUrl: imageUrl ?? this.imageUrl,
        categorieId: categorieId ?? this.categorieId,
        categorieNom: categorieNom ?? this.categorieNom,
        actif: actif ?? this.actif,
      );
}

/// Une catégorie du catalogue.
class Categorie {
  const Categorie({required this.id, required this.nom});

  final int id;
  final String nom;

  factory Categorie.fromJson(Map<String, dynamic> json) => Categorie(
        id: (json['id'] as num).toInt(),
        nom: (json['nom'] ?? '') as String,
      );
}
