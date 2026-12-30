import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ücretsiz platform (1.2.0+4) istemci sözleşmesi: uygulama kodu ödeme,
/// abonelik, ilan ücreti veya entitlement API'lerine BAĞLI DEĞİL. Böylece
/// Aşama 5D/5E'de bu sunucu nesneleri kaldırıldığında yeni sürüm etkilenmez.
/// Gerçek ticari işlevler (bayi tahsilatı, borç-gider, personel ödemesi)
/// bu yasaklara takılmaz.
void main() {
  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  String read(String p) => File(p).readAsStringSync();

  const forbidden = <String>[
    // İlan ücreti kolonları / RPC'leri
    'fee_status', 'fee_required', 'fee_amount_cents', 'fee_currency',
    'payment_reference', 'paid_at', 'listing_payment_intents',
    'create_listing_payment_intent', 'my_listing_fee',
    'get_listing_fee_amount_cents', 'is_listing_fee_required',
    // Abonelik / entitlement / lansman
    'my_entitlement', 'ensure_my_entitlement', 'activate_launch_premium_promo',
    'user_entitlements', 'user_campaign_notices', 'current_business_plan',
    'effective_supplier_plan',
    // Mağaza ödemesi
    'revenuecat', 'RevenueCat', 'purchases_flutter', 'Purchases.',
    'store_subscription_transactions', 'store_payment_events',
  ];

  test('lib/ içinde ücret / entitlement / RevenueCat referansı yok', () {
    expect(libFiles, isNotEmpty);
    final hits = <String>[];
    for (final f in libFiles) {
      final src = read(f.path);
      for (final token in forbidden) {
        if (src.contains(token)) hits.add('${f.path}: $token');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('pubspec ve Android manifest: mağaza ödeme bağımlılığı yok', () {
    expect(read('pubspec.yaml'), isNot(contains('purchases_flutter')));
    expect(
      read('android/app/src/main/AndroidManifest.xml'),
      isNot(contains('com.android.vending.BILLING')),
    );
  });

  test('ilan SELECT listeleri expires_at içerir, ücret kolonu içermez', () {
    for (final p in [
      'lib/features/jobs/repositories/supabase_job_offer_repository.dart',
      'lib/features/marketplace/repositories/supabase_market_listing_repository.dart',
    ]) {
      final src = read(p);
      expect(src, contains('expires_at'), reason: p);
      expect(src, isNot(contains('fee_')), reason: p);
    }
  });

  test('ilan insert/update satırları sunucu alanlarını göndermez', () {
    for (final p in [
      'lib/features/jobs/models/job_offer_post.dart',
      'lib/features/marketplace/models/market_listing.dart',
    ]) {
      final src = read(p);
      // Süre ve ücret sunucuda (trigger) belirlenir; istemci yazmaz.
      expect(RegExp(r"'expires_at'\s*:").hasMatch(src), isFalse, reason: p);
      expect(RegExp(r"'fee_[a-z_]+'\s*:").hasMatch(src), isFalse, reason: p);
    }
  });

  test('güncelleme kontrolü yalnız client_update_policy RPC kullanır', () {
    final src = read('lib/core/update/client_update_policy.dart');
    expect(src, contains("'client_update_policy'"));
    // app_runtime_config istemciye kapalı kalır.
    expect(
      libFiles.where((f) => read(f.path).contains('app_runtime_config')),
      isEmpty,
    );
  });
}
