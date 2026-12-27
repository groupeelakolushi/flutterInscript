import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../models/commande.dart';
import '../../models/produit.dart';
import '../../state/boutique_etat.dart';
import '../../theme.dart';
import 'formulaire_produit.dart';

/// Tableau de bord de l'administrateur : produits et commandes.
class EspaceAdmin extends StatefulWidget {
  const EspaceAdmin({super.key, required this.etat});

  final BoutiqueEtat etat;

  @override
  State<EspaceAdmin> createState() => _EspaceAdminState();
}

class _EspaceAdminState extends State<EspaceAdmin> {
  int _onglet = 0;
  List<Commande> _commandes = [];
  bool _chargeCommandes = false;
  String? _erreurCommandes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.etat.chargerCatalogue(tous: true);
      _chargerCommandes();
    });
  }

  Future<void> _chargerCommandes() async {
    setState(() {
      _chargeCommandes = true;
      _erreurCommandes = null;
    });
    try {
      final liste = await widget.etat.api.commandes();
      if (!mounted) return;
      setState(() => _commandes = liste);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 401) {
        _retourConnexion('Session expirée. Reconnectez-vous.');
        return;
      }
      setState(() => _erreurCommandes = e.message);
    } catch (_) {
      if (mounted) setState(() => _erreurCommandes = 'Impossible de charger les commandes.');
    } finally {
      if (mounted) setState(() => _chargeCommandes = false);
    }
  }

  void _retourConnexion(String message) {
    widget.etat.deconnexionAdmin();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Palette.alerte),
    );
    Navigator.of(context).pop();
  }

  Future<void> _deconnecter() async {
    await widget.etat.deconnexionAdmin();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.etat.admin;
    return AnimatedBuilder(
      animation: widget.etat,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Administration'),
            actions: [
              if (admin != null)
                Center(
                  child: Text(
                    '${admin['email']}',
                    style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                  ),
                ),
              IconButton(
                tooltip: 'Se déconnecter',
                onPressed: _deconnecter,
                icon: const Icon(Icons.logout_rounded),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Column(
            children: [
              // Barre d'onglets personnalisée (simple et lisible sur mobile).
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _Onglet(
                        icone: Icons.inventory_2_outlined,
                        libelle: 'Produits',
                        actif: _onglet == 0,
                        onTap: () => setState(() => _onglet = 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Onglet(
                        icone: Icons.receipt_long_outlined,
                        libelle: 'Commandes (${_commandes.length})',
                        actif: _onglet == 1,
                        onTap: () => setState(() => _onglet = 1),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _onglet == 0 ? _vueProduits() : _vueCommandes(),
              ),
            ],
          ),
          floatingActionButton: _onglet == 0
              ? FloatingActionButton.extended(
                  onPressed: _ouvrirFormulaire,
                  backgroundColor: Palette.accent,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('Nouveau produit'),
                )
              : null,
        );
      },
    );
  }

  // --- Onglet Produits -------------------------------------------------------

  Widget _vueProduits() {
    final etat = widget.etat;
    if (etat.chargement && etat.produits.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (etat.erreur != null && etat.produits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(etat.erreur!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => etat.chargerCatalogue(tous: true),
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }
    if (etat.produits.isEmpty) {
      return const Center(child: Text('Aucun produit. Ajoutez le premier !'));
    }

    return RefreshIndicator(
      onRefresh: () => etat.chargerCatalogue(tous: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: etat.produits.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final p = etat.produits[i];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              leading: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EEF5),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  p.nom.isNotEmpty ? p.nom[0].toUpperCase() : '?',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Palette.primaire),
                ),
              ),
              title: Text(p.nom, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${_prix(p.prix)} · stock ${p.stock}'
                '${p.actif ? '' : ' · masqué (inactif)'}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Modifier',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _ouvrirFormulaire(produit: p),
                  ),
                  IconButton(
                    tooltip: 'Supprimer',
                    icon: const Icon(Icons.delete_outline, color: Palette.alerte),
                    onPressed: () => _confirmerSuppression(p.id, p.nom),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _prix(double montant) {
    final chiffres = montant.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < chiffres.length; i++) {
      if (i > 0 && (chiffres.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(chiffres[i]);
    }
    return '$buffer FCFA';
  }

  /// Ouvre le formulaire de création ([produit] == null) ou de modification.
  Future<void> _ouvrirFormulaire({Produit? produit}) async {
    final messenger = ScaffoldMessenger.of(context);
    final resultat = await showModalBottomSheet<Produit>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FormulaireProduit(
        produit: produit,
        categories: widget.etat.categories,
      ),
    );
    if (resultat == null) return;

    try {
      if (produit == null) {
        await widget.etat.ajouterProduit(resultat);
      } else {
        await widget.etat.modifierProduit(resultat);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(produit == null ? 'Produit ajouté' : 'Produit modifié'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (e) {
      if (e.code == 401) {
        _retourConnexion('Session expirée. Reconnectez-vous.');
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Palette.alerte),
      );
    }
  }

  // --- Onglet Commandes ------------------------------------------------------

  Widget _vueCommandes() {
    if (_chargeCommandes && _commandes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreurCommandes != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erreurCommandes!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _chargerCommandes,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }
    if (_commandes.isEmpty) {
      return const Center(child: Text('Aucune commande pour le moment.'));
    }

    return RefreshIndicator(
      onRefresh: _chargerCommandes,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _commandes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _CarteCommande(
          commande: _commandes[i],
          onStatut: (statut) => _changerStatut(_commandes[i], statut),
        ),
      ),
    );
  }

  Future<void> _changerStatut(Commande c, String statut) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.etat.api.changerStatut(c.id, statut);
      setState(() {
        _commandes = _commandes
            .map((e) => e.id == c.id
                ? Commande(
                    id: e.id,
                    reference: e.reference,
                    nomClient: e.nomClient,
                    telephone: e.telephone,
                    adresse: e.adresse,
                    total: e.total,
                    statut: statut,
                    creeLe: e.creeLe,
                    email: e.email,
                    ville: e.ville,
                    note: e.note,
                    nbArticles: e.nbArticles,
                  )
                : e)
            .toList();
      });
    } on ApiException catch (e) {
      if (e.code == 401) {
        _retourConnexion('Session expirée. Reconnectez-vous.');
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Palette.alerte),
      );
    }
  }

  Future<void> _confirmerSuppression(int id, String nom) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le produit ?'),
        content: Text('« $nom » sera définitivement retiré du catalogue.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Palette.alerte),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.etat.supprimerProduit(id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Produit supprimé'), behavior: SnackBarBehavior.floating),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Palette.alerte),
      );
    }
  }
}

/// Bouton d'onglet.
class _Onglet extends StatelessWidget {
  const _Onglet({
    required this.icone,
    required this.libelle,
    required this.actif,
    required this.onTap,
  });

  final IconData icone;
  final String libelle;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: actif ? Palette.primaire : const Color(0xFFF1F4F8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icone, size: 18, color: actif ? Colors.white : Palette.primaire),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                libelle,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: actif ? Colors.white : Palette.primaire,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carte d'une commande dans la liste admin : infos client, articles, statut.
class _CarteCommande extends StatelessWidget {
  const _CarteCommande({required this.commande, required this.onStatut});

  final Commande commande;
  final ValueChanged<String> onStatut;

  @override
  Widget build(BuildContext context) {
    final c = commande;
    final couleur = _couleurStatut(c.statut);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.reference,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    libelleStatut(c.statut),
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: couleur),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${c.nomClient} · ${c.telephone}'),
            Text(
              '${c.adresse}${c.ville != null ? ', ${c.ville}' : ''}',
              style: styleSousTitre(context),
            ),
            if (c.email != null) Text(c.email!, style: styleSousTitre(context)),
            if (c.note != null) ...[
              const SizedBox(height: 6),
              Text('Note : ${c.note}', style: styleSousTitre(context)),
            ],
            const Divider(height: 20),
            Row(
              children: [
                Text(
                  '${c.nbArticles} article(s)',
                  style: styleSousTitre(context),
                ),
                const Spacer(),
                Text(
                  _formatPrix(c.total),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Palette.primaire),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: statutsCommande.contains(c.statut) ? c.statut : null,
              decoration: const InputDecoration(
                labelText: 'Statut de la commande',
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: statutsCommande
                  .map((s) => DropdownMenuItem(value: s, child: Text(libelleStatut(s))))
                  .toList(),
              onChanged: (v) {
                if (v != null && v != c.statut) onStatut(v);
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrix(double montant) {
    final chiffres = montant.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < chiffres.length; i++) {
      if (i > 0 && (chiffres.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(chiffres[i]);
    }
    return '$buffer FCFA';
  }

  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'livree':
        return Palette.succes;
      case 'annulee':
        return Palette.alerte;
      case 'expediee':
        return Palette.primaire;
      default:
        return Palette.accent;
    }
  }
}
