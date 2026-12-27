import 'package:flutter/material.dart';

import '../../models/produit.dart';
import '../../theme.dart';

/// Formulaire d'ajout / modification d'un produit.
///
/// Renvoie un [Produit] (avec son id quand il s'agit d'une modification)
/// lorsqu'on valide, ou `null` si l'utilisateur ferme sans valider.
class FormulaireProduit extends StatefulWidget {
  const FormulaireProduit({
    super.key,
    this.produit,
    required this.categories,
  });

  final Produit? produit;
  final List<Categorie> categories;

  @override
  State<FormulaireProduit> createState() => _FormulaireProduitState();
}

class _FormulaireProduitState extends State<FormulaireProduit> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nom;
  late final TextEditingController _description;
  late final TextEditingController _prix;
  late final TextEditingController _stock;
  late final TextEditingController _image;
  int? _categorieId;
  bool _actif = true;

  bool get _modification => widget.produit != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produit;
    _nom = TextEditingController(text: p?.nom ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _prix = TextEditingController(text: p == null ? '' : _nombre(p.prix));
    _stock = TextEditingController(text: p == null ? '0' : '${p.stock}');
    _image = TextEditingController(text: p?.imageUrl ?? '');
    _categorieId = p?.categorieId;
    _actif = p?.actif ?? true;
  }

  /// Affiche un prix sans décimales inutiles : 75000.0 -> "75000".
  String _nombre(double v) => v == v.roundToDouble() ? v.round().toString() : v.toString();

  @override
  void dispose() {
    for (final c in [_nom, _description, _prix, _stock, _image]) {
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
              Text(
                _modification ? 'Modifier le produit' : 'Nouveau produit',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nom,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nom du produit *',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Le nom est obligatoire' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _prix,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Prix (FCFA) *',
                        prefixIcon: Icon(Icons.sell_outlined),
                      ),
                      validator: (v) {
                        final val = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                        if (val == null) return 'Prix invalide';
                        if (val < 0) return 'Prix négatif';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Stock *',
                        prefixIcon: Icon(Icons.inventory_outlined),
                      ),
                      validator: (v) {
                        final val = int.tryParse((v ?? '').trim());
                        if (val == null) return 'Entier attendu';
                        if (val < 0) return 'Stock négatif';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _categorieId,
                decoration: const InputDecoration(
                  labelText: 'Catégorie',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Sans catégorie')),
                  ...widget.categories.map(
                    (c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.nom)),
                  ),
                ],
                onChanged: (v) => setState(() => _categorieId = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _image,
                decoration: const InputDecoration(
                  labelText: 'Adresse d\'une image (facultatif)',
                  prefixIcon: Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Produit visible dans la boutique'),
                value: _actif,
                activeThumbColor: Palette.accent,
                onChanged: (v) => setState(() => _actif = v),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _valider,
                icon: const Icon(Icons.save_outlined),
                label: Text(_modification ? 'Enregistrer les modifications' : 'Ajouter le produit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _valider() {
    if (!_formKey.currentState!.validate()) return;

    final prix = double.parse(_prix.text.trim().replaceAll(',', '.'));
    final stock = int.parse(_stock.text.trim());

    Navigator.pop(
      context,
      Produit(
        id: widget.produit?.id ?? 0,
        nom: _nom.text.trim(),
        description: _description.text.trim(),
        prix: prix,
        stock: stock,
        imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(),
        categorieId: _categorieId,
        actif: _actif,
      ),
    );
  }
}
