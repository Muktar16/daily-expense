import 'dart:async';

import 'package:flutter/services.dart';

/// Stores one JSON snapshot in public device storage so it survives an app
/// uninstall. The native side uses MediaStore (no raw path access needed).
class LocalBackupStore {
  LocalBackupStore({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.muktar.dailyexpense/local_backup';

  final MethodChannel _channel;

  /// False on platforms without the native snapshot channel (and in tests).
  Future<bool> isSupported() => _call<bool>('isSupported', fallback: false);

  Future<bool> hasReadPermission() =>
      _call<bool>('hasReadPermission', fallback: false);

  Future<bool> requestReadPermission() =>
      _call<bool>('requestReadPermission', fallback: false);

  Future<bool> ensureReadPermission() async {
    if (await hasReadPermission()) return true;
    return requestReadPermission();
  }

  /// Writes the snapshot, replacing any previous one.
  Future<bool> write(String json) => _call<bool>(
    'write',
    arguments: <String, Object?>{'json': json},
    fallback: false,
  );

  Future<String?> read() => _call<String?>('read', fallback: null);

  Future<bool> delete() => _call<bool>('delete', fallback: false);

  Future<T> _call<T>(
    String method, {
    Object? arguments,
    required T fallback,
  }) async {
    try {
      final value = await _channel.invokeMethod<T>(method, arguments);
      return value ?? fallback;
    } on MissingPluginException {
      return fallback;
    } on PlatformException {
      return fallback;
    }
  }
}
