import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('launch premium/listing migration contract', () {
    const migration =
        'supabase/migrations/20260923120000_launch_premium_and_listing_v1.sql';

    test(
      'promo activation is server-side, idempotent and uses server time',
      () {
        final sql = _read(migration);
        expect(sql.contains('activate_launch_premium_promo()'), isTrue);
        expect(sql.contains('security definer'), isTrue);
        expect(sql.contains("promo_status = 'not_started'"), isTrue);
        expect(sql.contains('now()'), isTrue);
        expect(sql.contains('premium_promo_months'), isTrue);
        expect(
          sql.contains(
            'grant execute on function public.activate_launch_premium_promo()',
          ),
          isTrue,
        );
      },
    );

    test('new listings get server-owned max 30 day expiry', () {
      final sql = _read(migration);
      expect(sql.contains("('listing_max_active_days', '30'::jsonb)"), isTrue);
      expect(
        sql.contains(
          'new.expires_at := now() + make_interval(days => v_days);',
        ),
        isTrue,
      );
      expect(
        sql.contains('new.expires_at := coalesce(new.expires_at'),
        isFalse,
      );
      expect(sql.contains('new.expires_at := old.expires_at;'), isTrue);
      expect(sql.contains('expire_old_listings()'), isTrue);
      expect(sql.contains('republish_listing('), isTrue);
    });

    test(
      'launch listing payments are disabled without deleting 50 TL infra',
      () {
        final sql = _read(migration);
        expect(
          sql.contains("('listing_payments_enabled', 'false'::jsonb)"),
          isTrue,
        );
        expect(sql.contains('firinnet_listing_fee_50'), isTrue);
        expect(sql.contains('get_listing_fee_amount_cents'), isTrue);
        expect(sql.contains('return 0;'), isTrue);
      },
    );

    test('legacy Pro products and rows continue as Premium access', () {
      final sql = _read(migration);
      expect(
        sql.contains("coalesce(e.plan, 'free') in ('premium', 'pro')"),
        isTrue,
      );
      expect(
        sql.contains(
          "('firinnet_bakery_pro_monthly',       'commercial', 'premium', 'subscription')",
        ),
        isTrue,
      );
      expect(
        sql.contains(
          "('firinnet_supplier_pro_monthly',     'wholesaler', 'premium', 'subscription')",
        ),
        isTrue,
      );
    });

    test('stale subscription events cannot shorten active paid access', () {
      final sql = _read(migration);
      expect(sql.contains('last_event_timestamp_ms'), isTrue);
      expect(sql.contains('p_event_timestamp_ms'), isTrue);
      expect(sql.contains('v_existing_expires_at > p_expires_at'), isTrue);
      expect(sql.contains('ignored_stale_subscription_event'), isTrue);
      expect(sql.contains('ignored_refunded_transaction'), isTrue);
      expect(
        sql.contains('Official event_timestamp_ms plus transaction id'),
        isTrue,
      );
    });

    test(
      'payment event claim supports retry and concurrent duplicate safety',
      () {
        final sql = _read(migration);
        expect(sql.contains('claim_store_payment_event'), isTrue);
        expect(sql.contains('complete_store_payment_event'), isTrue);
        expect(sql.contains('processing_attempts'), isTrue);
        expect(sql.contains("processing_status = 'processing'"), isTrue);
        expect(sql.contains("processing_status like 'ignored_%'"), isTrue);
        expect(sql.contains("p_processing_status = 'failed'"), isTrue);
      },
    );
  });

  group('RevenueCat Edge Function kaynakları repodan kaldırıldı', () {
    test('webhook / sync / listing confirm kaynakları yok', () {
      for (final fn in const [
        'revenuecat-webhook',
        'revenuecat-sync-my-entitlements',
        'revenuecat-confirm-listing-payment',
      ]) {
        expect(
          Directory('supabase/functions/$fn').existsSync(),
          isFalse,
          reason: fn,
        );
      }
    });
  });
}
