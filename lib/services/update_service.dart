import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class UpdateInfo {
  final int versionCode;
  final String versionName;
  final String url;
  final String notes;
  const UpdateInfo(this.versionCode, this.versionName, this.url, this.notes);
}

/// Verifică pe GitHub dacă există o versiune nouă a aplicației și o instalează.
class UpdateService {
  static const versionUrl =
      'https://github.com/GeorgeBogdanDragan/MySchedule/releases/latest/download/version.json';
  static const _channel = MethodChannel('ro.myschedule/update');

  static Future<int> currentBuild() async {
    try {
      return await _channel.invokeMethod<int>('versionCode') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Întoarce versiunea nouă, dacă există una mai nouă decât cea instalată.
  static Future<UpdateInfo?> check() async {
    final r = await http
        .get(Uri.parse(versionUrl))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) return null;
    final j = Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    final info = UpdateInfo(
      (j['versionCode'] as num).toInt(),
      j['versionName'] as String? ?? '',
      j['url'] as String,
      j['notes'] as String? ?? '',
    );
    final current = await currentBuild();
    return info.versionCode > current ? info : null;
  }

  /// Descarcă APK-ul și deschide instalatorul Android.
  /// Întoarce 'ok', 'permission' (trebuie permisă instalarea) sau un mesaj de eroare.
  static Future<String> install(String url) async {
    try {
      return await _channel.invokeMethod<String>('install', {'url': url}) ??
          'ok';
    } on PlatformException catch (e) {
      return e.message ?? 'Eroare la instalare';
    }
  }
}
