import 'package:firebase_core/firebase_core.dart';

/// Configurazione del servizio online di G4.
/// Progetto Firebase separato G4-Grotte, dati sotto il nodo g4/.
/// App Android registrata con package com.peppemvolpe.g4.
/// La chiave qui sotto è la chiave pubblica Android del progetto:
/// non mettere qui password o chiavi private.
class AppFirebaseOptions {
  static const bool configured = true;

  static const String apiKey = 'AIzaSyAG1x1-yy7AHMaAEfNwSy6KCUKjQbpSjzg';
  static const String androidAppId =
      '1:115914980778:android:556e129bdd683983e1bfd3';
  static const String messagingSenderId = '115914980778';
  static const String projectId = 'g4-grotte';
  static const String databaseUrl =
      'https://g4-grotte-default-rtdb.europe-west1.firebasedatabase.app';
  static const String authDomain = 'g4-grotte.firebaseapp.com';
  static const String storageBucket = 'g4-grotte.firebasestorage.app';

  static FirebaseOptions get currentPlatform => const FirebaseOptions(
        apiKey: apiKey,
        appId: androidAppId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        databaseURL: databaseUrl,
        authDomain: authDomain,
        storageBucket: storageBucket,
      );
}
