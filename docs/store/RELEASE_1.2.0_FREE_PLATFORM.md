# FırınNet 1.2.0 (+4) — Ücretsiz platform sürümü

FırınNet tamamen ücretsizdir: uygulama içi satın alma, abonelik, Premium paket,
ilan ücreti ve ödeme duvarı yoktur. Bu belge yayın kontrol listesidir.

## Sürüm notu (Play "Yenilikler" / App Store "Bu sürümdeki yenilikler")
```
FırınNet artık tamamen ücretsiz! Tüm özellikler herkese açık: şube, bayi defteri,
şoför, borç-gider, reçete, raporlar ve tedarikçi mağazası sınırsız. İlan yayınlamak
ücretsiz; ilanlar 30 gün yayında kalır ve tek dokunuşla yenilenir.
```

## Sunucu durumu (canlı, 2026-12-29)
- Aşama 1 + 5A–5C canlıda (`supabase/PHASE5_STATUS.md`).
- Eski sürümlerin (1.0.1+2, 1.1.0+3) kullandığı nesneler korunuyor:
  `my_entitlement`, `ensure_my_entitlement`, `user_entitlements`, `user_campaign_notices`,
  `activate_launch_premium_promo`, ilan tablolarındaki `fee_*` kolonları.

## Eski sürüm bağımlılıkları (1.0.1+2 … 1.1.0+3, kaynak taraması)
| Eski istemcinin kullandığı | Canlı durum | Eski istemcideki etki |
|---|---|---|
| `rpc ensure_my_entitlement`, `rpc my_entitlement` | var (herkes sınırsız) | çalışır; kilit yok |
| `from user_campaign_notices` (okuma/upsert) | var | çalışır |
| `rpc activate_launch_premium_promo` | var | çalışır |
| `select ... fee_status` (iş/pazar ilanı) | kolon var, değer `waived` | ödeme rozeti çıkmaz |
| `rpc create_listing_payment_intent` | **kaldırıldı (5C)** | yalnız "bekleyen ödeme" ilanda; canlıda bekleyen ilan 0 |
| edge `revenuecat-sync-my-entitlements`, `revenuecat-confirm-listing-payment` | **deploy edilmemiş** | hata yutulur; satın alma doğrulanamaz |
| RevenueCat SDK + mağaza ürünleri | istemci tarafı | **mağaza ürünleri aktifse eski sürüm satın alma başlatabilir** (aşağı bak) |

5D/5E bu kolonları/fonksiyonları kaldırır → eski sürümler bitmeden UYGULANMAZ.

## MANUEL — mağaza panelleri (yetki gerektirir, yapılmadı)
- [ ] **Google Play Console → Monetize → Products/Subscriptions:** tüm uygulama içi ürün ve
      abonelikleri **devre dışı bırak / arşivle** (eski sürümlerin satın alma başlatmasını engeller).
- [ ] **App Store Connect → In-App Purchases / Subscriptions:** satıştan kaldır.
- [ ] **RevenueCat dashboard:** projeyi/offering'leri devre dışı bırak; webhook'u sil.
- [ ] **Supabase secrets:** `REVENUECAT_REST_API_KEY`, `REVENUECAT_WEBHOOK_AUTH_TOKEN` kaldırıldı mı doğrula.
- [ ] **Play Data Safety:** "Satın alma geçmişi" / finansal bilgi beyanı varsa kaldır.
- [ ] **App Store Privacy:** "Purchases" veri türü varsa kaldır; "In-App Purchases" yok.
- [ ] **Store açıklamaları:** "Premium / Pro / abonelik / ücretli" ifadesi kalmadığını kontrol et.
- [ ] **Gizlilik politikası:** `docs/privacy/index.html` (26 Aralık 2026) main'e merge edilip
      GitHub Pages'te yayında olmalı (`https://futurebotcu.github.io/F-r-nNet/privacy/`).

## Yayın adımları
1. `scripts/build_release_supabase_aab.ps1` → imzalı AAB (1.2.0+4). iOS: macOS/Xcode makinesi.
2. Gerçek cihaz smoke: giriş, panel kartları kilitsiz, ilan oluştur/yenile, bayi teslimat + tahsilat,
   B2B talep/teklif, reçete, hesaplama, Akademi, push.
3. Play Internal → Closed → Production; App Store TestFlight → Review.
4. `client_update_policy` RPC canlıda: önce yalnız **önerilen** güncelleme
   (`client_recommended_build_android = 4`), zorunlu güncelleme ayrı onayla.
