@echo off
cd /d "%~dp0"
echo Atelier CNDCI - lancement du projet (flutter)
echo.
where flutter >nul 2>nul || (echo [!] Flutter est introuvable sur cet ordinateur. & echo     Installez-le : https://docs.flutter.dev/get-started/install & echo     puis fermez et rouvrez cette fenetre. & goto fin)
if not exist windows\runner call flutter create --project-name boutique_cndci --platforms=windows,web,android .
call flutter pub get
call flutter run -d windows

:fin
echo.
pause
