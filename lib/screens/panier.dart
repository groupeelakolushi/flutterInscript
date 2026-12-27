import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../state/boutique_etat.dart';
import '../theme.dart';
import 'commande_validee.dart';

/// Écran du panier : lignes, quantités, total et passage de commande.
class Panier extends StatelessWidget {
  const Panier({super.key, required this.etat, required this.onContinuer});

  final BoutiqueEtat etat;
  final VoidCallback onContinuer;

  @override
  Widget build(BuildContext context) {
    final lignes = etat.panier;

    if (lignes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 72, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text(
              'Votre panier est vide',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('Parcourez la boutique pour ajouter des produits.', style: styleSousTitre(context)),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onContinuer,
              icon: const Icon(Icons.storefront_rounded),
              label: const Text('Voir la boutique'),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, contraintes) {
        final large = contraintes.maxWidth >= 820;

        final liste = ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: lignes.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _LignePanierWidget(
            etat: etat,
            ligne: lignes[i],
          ),
        );

        final resume = _ResumePanier(etat: etat);

        if (large) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: liste),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: resume),
                ],
              ),
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            liste,
            const SizedBox(height: 16),
            resume,
          ],
        );
      },
    );
  }
}

/// Une ligne du panier : nom, prix unitaire, quantité modifiable, suppression.
class _LignePanierWidget extends StatelessWidget {
  const _LignePanierWidget({required this.etat, required this.ligne});

  final BoutiqueEtat etat;
  final LignePanier ligne;

  @override
  Widget build(BuildContext context) {
    final p = ligne.produit;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFFE8EEF5),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                p.nom.isNotEmpty ? p.nom[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Palette.primaire,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Config.prix(p.prix)} × ${ligne.quantite}',
                    style: styleSousTitre(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Config.prix(ligne.sousTotal),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Palette.primaire,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      onPressed: () => etat.definirQuantite(p.id, ligne.quantite - 1),
                    ),
                    Text('${ligne.quantite}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      onPressed: ligne.quantite < p.stock
                          ? () => etat.definirQuantite(p.id, ligne.quantite + 1)
                          : null,
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Retirer',
                      icon: const Icon(Icons.delete_outline, size: 20, color: Palette.alerte),
                      onPressed: () => etat.retirerDuPanier(p.id),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Récapitulatif : nombre d'articles, total et bouton de commande.
class _ResumePanier extends StatelessWidget {
  const _ResumePanier({required this.etat});

  final BoutiqueEtat etat;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Récapitulatif',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Articles (${etat.nbArticles})', style: styleSousTitre(context)),
                Text(Config.prix(etat.totalPanier), style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(
                  Config.prix(etat.totalPanier),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Palette.primaire,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _passerCommande(context),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Commander'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _confirmerVider(context),
              child: const Text('Vider le panier'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmerVider(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vider le panier ?'),
        content: const Text('Tous les articles sélectionnés seront retirés.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              etat.viderPanier();
              Navigator.pop(ctx);
            },
            child: const Text('Vider'),
          ),
        ],
      ),
    );
  }

  Future<void> _passerCommande(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigateur = Navigator.of(context);

    final donnees = await showModalBottomSheet<_InfosClient>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FormulaireCommande(total: etat.totalPanier),
    );
    if (donnees == null) return;

    try {
      final commande = await etat.api.passerCommande(
        nomClient: donnees.nom,
        telephone: donnees.telephone,
        adresse: donnees.adresse,
        email: donnees.email,
        ville: donnees.ville,
        note: donnees.note,
        lignes: etat.panier
            .map((l) => {'produit_id': l.produit.id, 'quantite': l.quantite})
            .toList(),
      );
      etat.viderPanier();
      // Le stock a changé : on rafraîchit le catalogue.
      await etat.chargerCatalogue();
      navigateur.push(
        MaterialPageRoute(builder: (_) => CommandeValidee(commande: commande)),
      );
    } on ApiException catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Palette.alerte),
      );
    }
  }
}

/// Données saisies par le client pour la livraison.
class _InfosClient {
  const _InfosClient({
    required this.nom,
    required this.telephone,
    required this.adresse,
    required this.email,
    required this.ville,
    required this.note,
  });

  final String nom;
  final String telephone;
  final String adresse;
  final String email;
  final String ville;
  final String note;
}

/// Formulaire de commande dans une feuille modale.
class _FormulaireCommande extends StatefulWidget {
  const _FormulaireCommande({required this.total});

  final double total;

  @override
  State<_FormulaireCommande> createState() => _FormulaireCommandeState();
}

class _FormulaireCommandeState extends State<_FormulaireCommande> {
  final _formKey = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _tel = TextEditingController();
  final _adresse = TextEditingController();
  final _email = TextEditingController();
  final _ville = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nom, _tel, _adresse, _email, _ville, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + insets),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Livraison',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text('Total à régler : ${Config.prix(widget.total)}', style: styleSousTitre(context)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nom,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nom complet *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Indiquez votre nom' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tel,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Téléphone *',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) => (v ?? '').trim().length < 6 ? 'Numéro trop court' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _adresse,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Adresse de livraison *',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Indiquez votre adresse' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ville,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Ville',
                  prefixIcon: Icon(Icons.location_city_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'E-mail (facultatif)',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
                  return ok ? null : 'E-mail invalide';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (facultatif)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _valider,
                icon: const Icon(Icons.send_rounded),
                label: const Text('Envoyer la commande'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _valider() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _InfosClient(
        nom: _nom.text.trim(),
        telephone: _tel.text.trim(),
        adresse: _adresse.text.trim(),
        email: _email.text.trim(),
        ville: _ville.text.trim(),
        note: _note.text.trim(),
      ),
    );
  }
}
