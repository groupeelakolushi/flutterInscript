import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'config.dart';
import 'screens/accueil_visiteur.dart';
import 'screens/admin/connexion_admin.dart';
import 'state/boutique_etat.dart';
import 'theme.dart';

void main() => runApp(const BoutiqueApp());

/// Application Boutique CNDCI : espace visiteur + espace administrateur.
class BoutiqueApp extends StatefulWidget {
  const BoutiqueApp({super.key});

  @override
  State<BoutiqueApp> createState() => _BoutiqueAppState();
}

class _BoutiqueAppState extends State<BoutiqueApp> {
  late final BoutiqueEtat _etat;

  @override
  void initState() {
    super.initState();
    _etat = BoutiqueEtat(ApiClient());
  }

  @override
  void dispose() {
    _etat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boutique CNDCI',
      debugShowCheckedModeBanner: false,
      theme: themeBoutique(),
      home: AccueilPrincipal(etat: _etat),
    );
  }
}

/// Écran d'entrée : choix entre l'espace visiteur et l'espace administrateur.
class AccueilPrincipal extends StatelessWidget {
  const AccueilPrincipal({super.key, required this.etat});

  final BoutiqueEtat etat;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(
                    color: Palette.primaire,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.storefront_rounded, size: 48, color: Colors.white),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Boutique CNDCI',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Palette.texte),
                ),
                const SizedBox(height: 8),
                Text(
                  'Achetez en ligne, ou gérez le catalogue et les commandes.',
                  textAlign: TextAlign.center,
                  style: styleSousTitre(context),
                ),
                const SizedBox(height: 28),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  alignment: WrapAlignment.center,
                  children: [
                    _CarteChoix(
                      icone: Icons.shopping_bag_outlined,
                      titre: 'Je suis visiteur',
                      texte: 'Parcourir les produits et passer une commande.',
                      couleur: Palette.accent,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => AccueilVisiteur(etat: etat)),
                      ),
                    ),
                    _CarteChoix(
                      icone: Icons.admin_panel_settings_outlined,
                      titre: 'Espace administrateur',
                      texte: 'Ajouter des produits et suivre les commandes.',
                      couleur: Palette.primaire,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ConnexionAdmin(etat: etat)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'API : ${Config.apiUrl}',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grande carte cliquable de choix d'espace.
class _CarteChoix extends StatelessWidget {
  const _CarteChoix({
    required this.icone,
    required this.titre,
    required this.texte,
    required this.couleur,
    required this.onTap,
  });

  final IconData icone;
  final String titre;
  final String texte;
  final Color couleur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icone, color: couleur, size: 28),
                ),
                const SizedBox(height: 14),
                Text(
                  titre,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(texte, style: styleSousTitre(context)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Entrer',
                      style: TextStyle(fontWeight: FontWeight.w700, color: couleur),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 18, color: couleur),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
