import 'package:flutter/material.dart';

import '../models/produit.dart';
import '../state/boutique_etat.dart';
import '../theme.dart';
import '../widgets/carte_produit.dart';
import 'detail_produit.dart';
import 'panier.dart';

/// Coquille de l'espace visiteur : barre du haut + navigation (accueil, panier).
class AccueilVisiteur extends StatefulWidget {
  const AccueilVisiteur({super.key, required this.etat});

  final BoutiqueEtat etat;

  @override
  State<AccueilVisiteur> createState() => _AccueilVisiteurState();
}

class _AccueilVisiteurState extends State<AccueilVisiteur> {
  int _onglet = 0;

  @override
  void initState() {
    super.initState();
    // Premier chargement du catalogue.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.etat.produits.isEmpty) widget.etat.chargerCatalogue();
    });
  }

  void _allerAuPanier() => setState(() => _onglet = 1);

  @override
  Widget build(BuildContext context) {
    final etat = widget.etat;
    return AnimatedBuilder(
      animation: etat,
      builder: (context, _) {
        final pages = [
          _Catalogue(etat: etat, onOuvrirPanier: _allerAuPanier),
          Panier(etat: etat, onContinuer: () => setState(() => _onglet = 0)),
        ];

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.storefront_rounded, size: 26),
                SizedBox(width: 10),
                Text('Boutique CNDCI'),
              ],
            ),
            actions: [
              _BoutonPanier(
                nbArticles: etat.nbArticles,
                onTap: _allerAuPanier,
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: IndexedStack(index: _onglet, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _onglet,
            onDestinationSelected: (i) => setState(() => _onglet = i),
            backgroundColor: Colors.white,
            indicatorColor: Palette.accent.withValues(alpha: 0.18),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.grid_view_rounded),
                selectedIcon: Icon(Icons.grid_view_rounded, color: Palette.accent),
                label: 'Boutique',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: etat.nbArticles > 0,
                  label: Text('${etat.nbArticles}'),
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
                selectedIcon: const Icon(Icons.shopping_bag, color: Palette.accent),
                label: 'Panier',
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Bouton du panier dans la barre du haut, avec pastille du nombre d'articles.
class _BoutonPanier extends StatelessWidget {
  const _BoutonPanier({required this.nbArticles, required this.onTap});

  final int nbArticles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Panier',
      onPressed: onTap,
      icon: Badge(
        isLabelVisible: nbArticles > 0,
        label: Text('$nbArticles'),
        backgroundColor: Palette.accent,
        child: const Icon(Icons.shopping_bag_outlined),
      ),
    );
  }
}

/// Page d'accueil : recherche, filtres de catégories et grille de produits.
class _Catalogue extends StatelessWidget {
  const _Catalogue({required this.etat, required this.onOuvrirPanier});

  final BoutiqueEtat etat;
  final VoidCallback onOuvrirPanier;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: etat.chargerCatalogue,
      child: LayoutBuilder(
        builder: (context, contraintes) {
          final largeur = contraintes.maxWidth;
          final colonnes = largeur >= 1200
              ? 4
              : largeur >= 820
                  ? 3
                  : largeur >= 560
                      ? 2
                      : 1;

          final entete = _EnteteCatalogue(
            etat: etat,
            colonnes: colonnes,
          );

          if (etat.chargement && etat.produits.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (etat.erreur != null && etat.produits.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                entete,
                const SizedBox(height: 40),
                _MessageErreur(
                  message: etat.erreur!,
                  onReessayer: etat.chargerCatalogue,
                ),
              ],
            );
          }

          final produits = etat.produitsFiltres;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              entete,
              const SizedBox(height: 18),
              if (produits.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(
                    child: Text('Aucun produit ne correspond à votre recherche.'),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: produits.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: colonnes,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: colonnes == 1 ? 1.55 : 0.78,
                  ),
                  itemBuilder: (context, i) => CarteProduit(
                    produit: produits[i],
                    onOuvrir: () => _ouvrirDetail(context, produits[i]),
                    onAjouter: () => _ajouterAuPanier(context, produits[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _ouvrirDetail(BuildContext context, Produit p) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailProduit(etat: etat, produit: p, onVoirPanier: onOuvrirPanier),
      ),
    );
  }

  void _ajouterAuPanier(BuildContext context, Produit p) {
    final ok = etat.ajouterAuPanier(p);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? '« ${p.nom} » ajouté au panier' : 'Stock maximal atteint pour ce produit'),
        behavior: SnackBarBehavior.floating,
        action: ok
            ? SnackBarAction(
                label: 'Voir le panier',
                onPressed: onOuvrirPanier,
              )
            : null,
      ),
    );
  }
}

/// Bandeau d'accueil + champs de recherche + puces de catégories.
class _EnteteCatalogue extends StatelessWidget {
  const _EnteteCatalogue({required this.etat, required this.colonnes});

  final BoutiqueEtat etat;
  final int colonnes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1B3A5C), Color(0xFF2C5C8A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bienvenue à la boutique CNDCI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choisissez vos produits, remplissez votre panier et commandez en quelques clics.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: etat.definirRecherche,
                decoration: InputDecoration(
                  hintText: 'Rechercher un produit…',
                  prefixIcon: const Icon(Icons.search),
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (etat.categories.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Tout'),
                selected: etat.categorieFiltre == null,
                onSelected: (_) => etat.definirCategorie(null),
              ),
              ...etat.categories.map(
                (c) => ChoiceChip(
                  label: Text(c.nom),
                  selected: etat.categorieFiltre == c.id,
                  onSelected: (_) => etat.definirCategorie(
                    etat.categorieFiltre == c.id ? null : c.id,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Bloc d'erreur avec bouton « Réessayer ».
class _MessageErreur extends StatelessWidget {
  const _MessageErreur({required this.message, required this.onReessayer});

  final String message;
  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          children: [
            const Icon(Icons.wifi_off_rounded, size: 56, color: Palette.alerte),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onReessayer,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
