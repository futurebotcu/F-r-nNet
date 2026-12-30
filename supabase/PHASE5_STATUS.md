# Ücretsiz platform — Aşama 5A–5C durumu

**Durum:** 5A, 5B ve 5C **2026-12-29** tarihinde canlı Supabase'de (`sjeqwiqgwzagengdukye`, PostgreSQL 17.6)
uygulandı ve doğrulandı. Her aşama tek işlemde çalıştı (`psql -X -1 -v ON_ERROR_STOP=1`, pooler, TLS `verify-full`);
migration geçmiş kaydı aynı işlemde yazıldı. Uygulamadan hemen önce tam yedek alındı ve bütünlüğü doğrulandı.

| Sürüm | Ad | Migration | SHA256 |
|---|---|---|---|
| `20261229201502` | `free_platform_phase5a_drop_store_webhook` | `migrations/20261229201502_free_platform_phase5a_drop_store_webhook.sql` | `38BC860D332077EAFE1CAE1E9BC76B44203321D88F0EAAE9B0C2A71469E15EB1` |
| `20261229201512` | `free_platform_phase5b_drop_launch_machinery` | `migrations/20261229201512_free_platform_phase5b_drop_launch_machinery.sql` | `80907C446DB8AD04218DFE1305D088ACDF1847F75BC9F71657E5F7FD9C373111` |
| `20261229201522` | `free_platform_phase5c_listing_expiry_swap` | `migrations/20261229201522_free_platform_phase5c_listing_expiry_swap.sql` | `6901714BF5D36F2951F0229318A988EE36ECAC650CF33FA22E2BBD06FC658FC2` |

Migration dosyaları canlıda çalışan SQL ile **bayt bayt aynıdır** (başlıklarındaki
"TASLAK — CANLIYA UYGULANMADI" ifadesi bu yüzden değiştirilmedi; güncel durum bu belgedir).

## Ne değişti
- **5A:** mağaza ödeme/webhook altyapısı kaldırıldı (`store_payment_events`, `store_subscription_transactions` ve 7 fonksiyon).
- **5B:** lansman/kampanya mekanizması kaldırıldı (11 fonksiyon, 6 ayar anahtarı).
- **5C:** ilan ücreti mantığı kaldırıldı (`listing_payment_intents`, 8 fonksiyon, 2 ayar anahtarı);
  ilan süresi `normalize_listing_expiry()` trigger'ına taşındı (`listing_max_active_days` = 30).
- **Korunanlar (eski sürüm uyumluluğu, 5D/5E'ye kadar):** `user_entitlements`, `my_entitlement`,
  `ensure_my_entitlement`, `current_business_plan`, `effective_supplier_plan`, `activate_launch_premium_promo`
  ve iki ilan tablosundaki 12 eski ücret kolonu.

## Geri alma
Sıra her zaman **5C → 5B → 5A**. Her dosyanın başındaki koruma bloğu yanlış sırada durur.

- Dosyalar: `rollbacks/free_platform_phase5/` (SHA256: `SHA256SUMS.txt`).
- `pg_restore` çıktısı içerdikleri için (`\restrict` meta komutları) **yalnızca psql** ile çalışır:
  `psql -X -1 -v ON_ERROR_STOP=1 -f <dosya>`. Supabase CLI / MCP ile çalıştırılmaz.
- Superuser olmayan `postgres` rolüyle test edildi; nesneler, yetkiler ve ayar satırları (`updated_at` dahil)
  yedekteki hâline birebir döner.

## Test
- `tests/free_platform_phase5/p5_5c_smoke_rollback.sql`: 5C sonrası davranış testi (C01–C16), kendi
  işlemini geri alır, kalıcı yazmaz.

## Sırada
- 5D (ücret kolonları + entitlement nesneleri) ve 5E (plan fonksiyonları) **uygulanmadı**. Önkoşul:
  1.2.0+4 istemci yayını, `client_update_policy` ile zorunlu güncelleme ve eski sürüm kullanımının bitmesi.
