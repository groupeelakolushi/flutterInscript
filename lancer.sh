#!/bin/sh
# Atelier CNDCI : lancement du projet. Dans un terminal ouvert dans ce dossier : sh lancer.sh
cd "$(dirname "$0")" || exit 1
command -v flutter >/dev/null 2>&1 || { echo "Flutter est introuvable. Installez-le : https://docs.flutter.dev/get-started/install"; exit 1; }
flutter pub get && flutter run
