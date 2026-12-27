import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../state/boutique_etat.dart';
import '../../theme.dart';
import 'espace_admin.dart';

/// Écran de connexion de l'administrateur (e-mail + mot de passe).
class ConnexionAdmin extends StatefulWidget {
  const ConnexionAdmin({super.key, required this.etat});

  final BoutiqueEtat etat;

  @override
  State<ConnexionAdmin> createState() => _ConnexionAdminState();
}

class _ConnexionAdminState extends State<ConnexionAdmin> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _occupe = false;
  bool _visible = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Espace administrateur')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 42, color: Palette.primaire),
                      const SizedBox(height: 10),
                      const Text(
                        'Connexion administrateur',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Accès réservé à la gestion des produits et des commandes.',
                        textAlign: TextAlign.center,
                        style: styleSousTitre(context),
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'E-mail',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                        validator: (v) {
                          final t = (v ?? '').trim();
                          if (t.isEmpty) return 'Saisissez votre e-mail';
                          final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
                          return ok ? null : 'E-mail invalide';
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _motDePasse,
                        obscureText: !_visible,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _connecter(),
                        decoration: InputDecoration(
                          labelText: 'Mot de passe',
                          prefixIcon: const Icon(Icons.vpn_key_outlined),
                          suffixIcon: IconButton(
                            tooltip: _visible ? 'Masquer' : 'Afficher',
                            icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _visible = !_visible),
                          ),
                        ),
                        validator: (v) => (v ?? '').isEmpty ? 'Saisissez votre mot de passe' : null,
                      ),
                      if (_erreur != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Palette.alerte.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: Palette.alerte, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _erreur!,
                                  style: const TextStyle(color: Palette.alerte, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _occupe ? null : _connecter,
                        icon: _occupe
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.login_rounded),
                        label: Text(_occupe ? 'Connexion…' : 'Se connecter'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _connecter() async {
    if (_occupe) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _occupe = true;
      _erreur = null;
    });

    try {
      await widget.etat.connexionAdmin(_email.text.trim(), _motDePasse.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => EspaceAdmin(etat: widget.etat)),
      );
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } catch (_) {
      setState(() => _erreur = 'Connexion impossible. Réessayez.');
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }
}
