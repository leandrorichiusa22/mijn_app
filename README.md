# Mijn Taken

Een eenvoudige takenlijst-app in Flutter, voor persoonlijk gebruik op iPhone.

- `lib/main.dart`: de code van de app
- `pubspec.yaml`: projectinstellingen en packages
- `codemagic.yaml`: bouwinstructies voor Codemagic (maakt `MijnApp.ipa`)

Codemagic bouwt een niet-ondertekend `.ipa`-bestand. Met Sideloadly op Windows
onderteken je dat bestand met je eigen Apple ID en zet je het op je iPhone.
