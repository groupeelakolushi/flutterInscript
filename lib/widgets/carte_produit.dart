import 'package:flutter/material.dart';

import '../config.dart';
import '../models/produit.dart';
import '../theme.dart';

/// Carte d'un produit dans la grille du catalogue.
class CarteProduit extends StatelessWidget {
  const CarteProduit({
    super.key,
    required this.produit,
    required this.onOuvrir,
    required this.onAjouter,
  });

  final Produit produit;
  final VoidCallback onOuvrir;
  final VoidCallback onAjouter;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOuvrir,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Visuel du produit
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: _VisuelProduit(produit: produit),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (produit.categorieNom != null)
                    Text(
                      produit.categorieNom!.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700,
                        color: Palette.accent,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    produit.nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Palette.texte,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Config.prix(produit.prix),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Palette.primaire,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          produit.enStock ? 'En stock (${produit.stock})' : 'Rupture de stock',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: produit.enStock ? Palette.succes : Palette.alerte,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton.filled(
                        onPressed: produit.enStock ? onAjouter : null,
                        tooltip: 'Ajouter au panier',
                        style: IconButton.styleFrom(
                          backgroundColor: Palette.accent,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          padding: const EdgeInsets.all(8),
                          minimumSize: const Size(36, 36),
                        ),
                        icon: const Icon(Icons.add_shopping_cart, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Affiche l'image du produit si elle existe, sinon un aplat avec une icône.
class _VisuelProduit extends StatelessWidget {
  const _VisuelProduit({required this.produit});

  final Produit produit;

  @override
  Widget build(BuildContext context) {
    final url = produit.imageUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return Image.network(
        url,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _AplatProduit(produit: produit),
        loadingBuilder: (context, child, progression) =>
            progression == null ? child : _AplatProduit(produit: produit),
      );
    }
    return _AplatProduit(produit: produit);
  }
}

/// Repli visuel : dégradé + première lettre du produit.
class _AplatProduit extends StatelessWidget {
  const _AplatProduit({required this.produit});

  final Produit produit;

  @override
  Widget build(BuildContext context) {
    final initiale = produit.nom.isNotEmpty ? produit.nom[0].toUpperCase() : '?';
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE8EEF5), Color(0xFFD6E2F0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initiale,
        style: const TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w800,
          color: Palette.primaire,
        ),
      ),
    );
  }
}
