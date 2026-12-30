import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Sunucunun bu uygulama sürümü için güncelleme önerisi.
///
/// Kullanıcıyı ASLA kilitlemez: [required] bile "Şimdilik devam et" ile geçilir.
/// Bilinmeyen değer, hata, zaman aşımı veya sunucuda RPC yoksa → [ok].
enum ClientUpdateStatus { ok, recommended, required }

@immutable
class ClientUpdatePolicy {
  const ClientUpdatePolicy({
    this.status = ClientUpdateStatus.ok,
    this.storeUrl,
    this.message,
  });

  static const ClientUpdatePolicy ok = ClientUpdatePolicy();

  final ClientUpdateStatus status;
  final String? storeUrl;
  final String? message;

  /// RPC yanıtı (jsonb nesnesi ya da tek satırlık liste) → politika.
  /// Beklenmeyen her biçim [ok] döner.
  static ClientUpdatePolicy fromResponse(Object? raw) {
    final Object? row = raw is List ? (raw.isEmpty ? null : raw.first) : raw;
    if (row is! Map) return ok;
    final status = switch (row['status']) {
      'recommended' => ClientUpdateStatus.recommended,
      'required' => ClientUpdateStatus.required,
      _ => ClientUpdateStatus.ok,
    };
    if (status == ClientUpdateStatus.ok) return ok;
    String? text(Object? v) =>
        v is String && v.trim().isNotEmpty ? v.trim() : null;
    final url = text(row['store_url']);
    return ClientUpdatePolicy(
      status: status,
      // Yalnız https mağaza bağlantısı açılır.
      storeUrl: url != null && url.startsWith('https://') ? url : null,
      message: text(row['message']),
    );
  }
}

/// Güncelleme politikasını sorar. Uygulamanın açılışını bekletmez; her hata
/// durumunda [ClientUpdatePolicy.ok] döner (fail-open).
abstract class ClientUpdateRepository {
  Future<ClientUpdatePolicy> fetch({
    required String platform,
    required int build,
  });
}

class SupabaseClientUpdateRepository implements ClientUpdateRepository {
  SupabaseClientUpdateRepository(
    this._client, {
    this.timeout = const Duration(seconds: 3),
  });

  final sb.SupabaseClient _client;
  final Duration timeout;

  @override
  Future<ClientUpdatePolicy> fetch({
    required String platform,
    required int build,
  }) async {
    try {
      final raw = await _client.rpc(
        'client_update_policy',
        params: {'p_platform': platform, 'p_build': build},
      ).timeout(timeout);
      return ClientUpdatePolicy.fromResponse(raw);
    } catch (_) {
      // Ağ hatası, zaman aşımı, eski sunucu (RPC yok) → kullanıcı etkilenmez.
      return ClientUpdatePolicy.ok;
    }
  }
}

/// Test ve yerel mod: her zaman [ClientUpdatePolicy.ok].
class NoopClientUpdateRepository implements ClientUpdateRepository {
  const NoopClientUpdateRepository();

  @override
  Future<ClientUpdatePolicy> fetch({
    required String platform,
    required int build,
  }) async =>
      ClientUpdatePolicy.ok;
}
