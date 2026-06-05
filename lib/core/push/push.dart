import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../supabase.dart';

/// Inicialização de push (FCM). Tudo é defensivo: se o Firebase ainda não estiver
/// configurado (sem google-services.json / GoogleService-Info.plist), o app
/// continua funcionando sem push.
class PushService {
  static bool _initialized = false;

  /// Chamada uma vez no [main]. Usa os arquivos nativos de config do Firebase.
  static Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      await FirebaseMessaging.instance.requestPermission();
      _initialized = true;
    } catch (e) {
      debugPrint('Push desativado (Firebase não configurado): $e');
    }
  }

  /// Registra o token do dispositivo para o usuário logado, para receber o
  /// "Sunday 8am Brief". Idempotente (upsert).
  static Future<void> registerToken() async {
    if (!_initialized || currentUser == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await supabase.from('device_tokens').upsert({
        'user_id': currentUser!.id,
        'fcm_token': token,
        'platform': defaultTargetPlatform.name,
      }, onConflict: 'fcm_token');
    } catch (e) {
      debugPrint('Falha ao registrar token de push: $e');
    }
  }
}
