import 'package:flutter/material.dart';

import '../config.dart';
import '../models/commande.dart';
import '../theme.dart';

/// Écran de confirmation affiché après l'envoi d'une commande.
class CommandeValidee extends StatelessWidget {
  const CommandeValidee({super.key, required this.commande});

  final Commande commande;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Commande envoyée')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Palette.succes.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded, size: 46, color: Palette.succes),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Merci pour votre commande !',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Votre commande a bien été enregistrée. Nous vous contacterons pour la livraison.',
                      textAlign: TextAlign.center,
                      style: styleSousTitre(context),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F4F8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          _LigneInfo(label: 'Référence', valeur: commande.reference),
                          const SizedBox(height: 8),
                          _LigneInfo(label: 'Total', valeur: Config.prix(commande.total)),
                          const SizedBox(height: 8),
                          _LigneInfo(label: 'Statut', valeur: libelleStatut(commande.statut)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                        child: const Text('Retour à la boutique'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LigneInfo extends StatelessWidget {
  const _LigneInfo({required this.label, required this.valeur});

  final String label;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: styleSousTitre(context)),
        Text(valeur, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
