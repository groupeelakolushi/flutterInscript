import 'package:flutter_test/flutter_test.dart';

import 'package:boutique_cndci/api/api_client.dart';
import 'package:boutique_cndci/config.dart';
import 'package:boutique_cndci/main.dart';
import 'package:boutique_cndci/models/produit.dart';
import 'package:boutique_cndci/state/boutique_etat.dart';

/// Client HTTP factice : les tests n'ont besoin d'aucun serveur.
class ApiClientFake extends ApiClient {}

/// Tests simples de l'application (sans réseau ni base).
void main() {
  test('formatage des prix', () {
    expect(Config.prix(75000), '75 000 FCFA');
    expect(Config.prix(500), '500 FCFA');
    expect(Config.prix(1250000), '1 250 000 FCFA');
  });

  test('lecture d un produit depuis le JSON de l API', () {
    final p = Produit.fromJson({
      'id': 3,
      'nom': 'Souris sans fil',
      'description': 'Souris silencieuse',
      'prix': 6500,
      'stock': 40,
      'image_url': null,
      'categorie_id': 2,
      'categorie_nom': 'Accessoires',
      'actif': 1,
    });
    expect(p.id, 3);
    expect(p.prix, 6500);
    expect(p.enStock, isTrue);
    expect(p.categorieNom, 'Accessoires');
  });

  test('panier : ajout borné par le stock', () {
    final etat = BoutiqueEtat(ApiClientFake());
    const produit = Produit(
      id: 1,
      nom: 'Écran 24 pouces',
      description: '',
      prix: 42000,
      stock: 2,
    );
    expect(etat.ajouterAuPanier(produit), isTrue);
    expect(etat.ajouterAuPanier(produit), isTrue);
    expect(etat.ajouterAuPanier(produit), isFalse); // stock atteint
    expect(etat.nbArticles, 2);
    expect(etat.totalPanier, 84000);

    etat.definirQuantite(1, 1);
    expect(etat.nbArticles, 1);
    etat.retirerDuPanier(1);
    expect(etat.panier, isEmpty);
  });

  testWidgets('écran d entrée : visiteur et administrateur', (tester) async {
    await tester.pumpWidget(const BoutiqueApp());
    await tester.pump();

    expect(find.text('Boutique CNDCI'), findsOneWidget);
    expect(find.text('Je suis visiteur'), findsOneWidget);
    expect(find.text('Espace administrateur'), findsOneWidget);
  });
}
