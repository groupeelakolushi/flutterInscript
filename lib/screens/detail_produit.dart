import 'package:flutter/material.dart';

import '../config.dart';
import '../models/produit.dart';
import '../state/boutique_etat.dart';
import '../theme.dart';

/// Fiche détaillée d'un produit, ouverte depuis la grille du catalogue.
class DetailProduit extends StatefulWidget {
  const DetailProduit({
    super.key,
    required this.etat,
    required this.produit,
    required this.onVoirPanier,
  });

  final BoutiqueEtat etat;
  final Produit produit;
  final VoidCallback onVoirPanier;

  @override
  State<DetailProduit> createState() => _DetailProduitState();
}

class _DetailProduitState extends State<DetailProduit> {
  int _quantite = 1;

  @override
  Widget build(BuildContext context) {
    final p = widget.produit;
    return Scaffold(
      appBar: AppBar(title: Text(p.nom, overflow: TextOverflow.ellipsis)),
      body: AnimatedBuilder(
        animation: widget.etat,
        builder: (context, _) {
          final dansPanier =
              widget.etat.panier.where((l) => l.produit.id == p.id).fold<int>(0, (s, l) => s + l.quantite);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                height: 280,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: _Visuel(p),
              ),
              const SizedBox(height: 16),
              if (p.categorieNom != null)
                Text(
                  p.categorieNom!.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: Palette.accent,
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                p.nom,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Palette.texte,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                Config.prix(p.prix),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Palette.primaire,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                p.enStock ? 'En stock (${p.stock} disponible)' : 'Rupture de stock',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.enStock ? Palette.succes : Palette.alerte,
                ),
              ),
              const SizedBox(height: 16),
              if (p.description.isNotEmpty) ...[
                const Text('Description', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(p.description, style: const TextStyle(height: 1.5)),
                const SizedBox(height: 20),
              ],
              if (p.enStock)
                Row(
                  children: [
                    const Text('Quantité', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 16),
                    _SelecteurQuantite(
                      quantite: _quantite,
                      max: p.stock,
                      onChanged: (v) => setState(() => _quantite = v),
                    ),
                  ],
                ),
              if (dansPanier > 0) ...[
                const SizedBox(height: 12),
                Text(
                  '$dansPanier déjà dans votre panier',
                  style: styleSousTitre(context),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: p.enStock ? _ajouter : null,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Ajouter au panier'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onVoirPanier();
                },
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Voir mon panier'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _ajouter() {
    final ok = widget.etat.ajouterAuPanier(widget.produit, quantite: _quantite);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? 'Ajouté au panier' : 'Stock maximal atteint'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (ok) setState(() => _quantite = 1);
  }
}

class _Visuel extends StatelessWidget {
  const _Visuel(this.produit);

  final Produit produit;

  @override
  Widget build(BuildContext context) {
    final url = produit.imageUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _repli(),
      );
    }
    return _repli();
  }

  Widget _repli() {
    final initiale = produit.nom.isNotEmpty ? produit.nom[0].toUpperCase() : '?';
    return Container(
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
          fontSize: 80,
          fontWeight: FontWeight.w800,
          color: Palette.primaire,
        ),
      ),
    );
  }
}

/// Sélecteur − / + borné entre 1 et [max].
class _SelecteurQuantite extends StatelessWidget {
  const _SelecteurQuantite({
    required this.quantite,
    required this.max,
    required this.onChanged,
  });

  final int quantite;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          onPressed: quantite > 1 ? () => onChanged(quantite - 1) : null,
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '$quantite',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.outlined(
          onPressed: quantite < max ? () => onChanged(quantite + 1) : null,
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}
