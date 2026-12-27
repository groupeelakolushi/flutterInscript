import 'package:flutter/foundation.dart';

/// Configuration globale de l'application.
class Config {
  Config._();

  /// Adresse de l'API PHP (dossier `api/` du projet).
  ///
  /// Pour la forcer au lancement :
  ///   flutter run --dart-define=API_URL=http://192.168.1.20:8000
  /// Par défaut : le serveur local sur le port 8000.
  ///
  /// Depuis un émulateur Android, `localhost` désigne le téléphone lui-même :
  /// on utilise alors 10.0.2.2, qui pointe vers l'ordinateur.
  static const String _definie = String.fromEnvironment('API_URL');

  static String get apiUrl {
    if (_definie.isNotEmpty) return _definie;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  /// Devise affichée après les montants.
  static const String devise = 'FCFA';

  /// Formate un montant : « 75 000 FCFA ».
  static String prix(double montant) {
    final chiffres = montant.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < chiffres.length; i++) {
      if (i > 0 && (chiffres.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(chiffres[i]);
    }
    return '$buffer $devise';
  }
}
