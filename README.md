# FırınNet

[![Flutter CI](https://github.com/futurebotcu/F-r-nNet/actions/workflows/flutter.yml/badge.svg)](https://github.com/futurebotcu/F-r-nNet/actions/workflows/flutter.yml)

**A vertical social network, B2B marketplace and business ledger for the bakery industry.**
**Fırıncılık sektörü için dikey sosyal ağ, B2B pazar yeri ve işletme defteri.**

📱 [Google Play](https://play.google.com/store/apps/details?id=com.firinnet.firin_defter)

---

## Project Overview / Proje Hakkında

**EN** — FırınNet brings bakeries, master bakers and wholesale suppliers in Türkiye together in one mobile app. It combines a social feed, job and marketplace listings, a B2B quote marketplace with suppliers, and daily operational tools such as a dealer ledger, production and waste tracking, and end-of-day reports. The product was designed from first-hand experience running a bakery.

**TR** — FırınNet; Türkiye'deki fırınları, ustaları ve toptancıları tek bir mobil uygulamada buluşturur. Sosyal akışı, iş ve pazar ilanlarını, tedarikçilerle B2B teklif pazarını ve bayi defteri, üretim/fire takibi, gün sonu raporu gibi günlük operasyon araçlarını bir araya getirir. Ürün, bizzat fırın işletmeciliği deneyiminden yola çıkılarak tasarlandı.

## Problem & Purpose / Problem ve Amaç

**EN** — Day-to-day bakery work still runs on phone calls, paper ledgers and scattered messaging groups. Finding a skilled baker, comparing supplier offers or tracking what each dealer owes is slow and error-prone. FırınNet aims to move the sector's communication, trade and bookkeeping into a single purpose-built tool.

**TR** — Fırıncılıkta günlük iş hâlâ telefon, kâğıt defter ve dağınık mesaj gruplarıyla yürüyor. Usta bulmak, tedarikçi tekliflerini karşılaştırmak ya da bayilerin borç/alacağını takip etmek yavaş ve hataya açık. FırınNet'in amacı sektörün iletişimini, ticaretini ve defter tutma işini tek ve sektöre özel bir araca taşımaktır.

## Key Features / Temel Özellikler

| EN | TR |
|---|---|
| Social feed, posts (text/image/video), stories, comments, groups | Sosyal akış, gönderiler (metin/görsel/video), hikâyeler, yorumlar, gruplar |
| Job listings (hiring / looking for work) and product & equipment marketplace | İş ilanları (usta arıyor / iş arıyorum), ürün ve ekipman pazarı |
| B2B market: quote requests and supplier replies | B2B pazar: teklif talepleri ve tedarikçi yanıtları |
| Dealer ledger (overview, dealers, transactions, reports, end-of-day) with PDF statements | Bayi defteri (genel bakış, bayiler, hareketler, raporlar, gün sonu) ve PDF hesap özeti |
| Bakery panel: production, waste, daily report; recipe library and calculator | Fırın paneli: üretim, fire, gün sonu; reçete kütüphanesi ve hesaplama makinesi |
| Subscriptions and paid listings via RevenueCat, confirmed server-side | RevenueCat ile abonelik ve ücretli ilan; onay sunucu tarafında |
| Messaging and push notifications | Mesajlaşma ve anlık bildirimler |
| Academy: educational content feed | Akademi: eğitim içerik akışı |
| In-app account deletion (KVKK / Google Play compliant) | Uygulama içi hesap silme (KVKK / Google Play uyumlu) |

## Technology Stack / Teknoloji Altyapısı

| Layer / Katman | Technology / Teknoloji |
|---|---|
| Mobile / Mobil | Flutter 3.35, Dart, Riverpod, GoRouter |
| Backend | Supabase — PostgreSQL, Auth, Storage, Row Level Security, Edge Functions (Deno / TypeScript) |
| Payments / Ödeme | RevenueCat (`purchases_flutter`) + server-side webhook & confirmation functions |
| Notifications / Bildirim | Firebase Cloud Messaging |
| Testing / Test | `flutter_test` (unit, widget, golden), Patrol, Maestro |
| CI | GitHub Actions |

## Architecture / Mimari

```
Flutter app (lib/features/* — 27 feature modules)
   │  anon key via --dart-define, user JWT
   ▼
Supabase ── PostgreSQL + RLS (94 migrations in supabase/migrations)
   │
   └── Edge Functions (supabase/functions)
         ├─ revenuecat-webhook, revenuecat-confirm-listing-payment,
         │  revenuecat-sync-my-entitlements   → payments & entitlements
         ├─ push-dispatch                      → FCM notifications
         ├─ academy-worker                     → academy content
         ├─ send-partner-business-application-email
         └─ delete-account                     → account deletion
```

**EN** — Features are organised as independent modules under `lib/features/`. The database schema and access rules are versioned as SQL migrations. Payment state is written only by server-side functions; the `service_role` key never reaches the mobile app.

**TR** — Özellikler `lib/features/` altında bağımsız modüller olarak düzenlenmiştir. Veritabanı şeması ve erişim kuralları SQL migration'ları olarak sürümlenir. Ödeme durumu yalnızca sunucu tarafındaki fonksiyonlar tarafından yazılır; `service_role` anahtarı mobil uygulamaya hiçbir zaman verilmez.

## Testing / Testler

**EN** — The repository contains 290+ Dart test files (unit, widget and golden tests), Patrol integration tests and a Maestro flow. GitHub Actions runs `flutter analyze`, `flutter test` and a debug APK build on every push and pull request.

**TR** — Depoda 290'dan fazla Dart test dosyası (birim, widget ve golden testleri), Patrol entegrasyon testleri ve bir Maestro akışı bulunur. GitHub Actions her push ve pull request'te `flutter analyze`, `flutter test` ve debug APK derlemesi çalıştırır.

```bash
flutter analyze
flutter test --exclude-tags golden
flutter build apk --debug
```

## Current Status / Mevcut Durum

**EN** — Available on Google Play. Development is active (480+ commits, 120 pull requests); work on the B2B marketplace continues. This README does not publish user, download or revenue figures.

**TR** — Google Play'de yayında. Geliştirme aktif olarak sürüyor (480+ commit, 120 pull request); B2B pazar yeri üzerindeki çalışmalar devam ediyor. Bu README kullanıcı, indirme veya gelir rakamı paylaşmaz.

## Installation / Kurulum

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://<your-project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-anon-key>
```

**EN** — Keys are supplied at build time and are never committed. Without them the app starts with local/mock fallbacks. Release signing is documented in [`ANDROID_SIGNING_RUNBOOK.md`](ANDROID_SIGNING_RUNBOOK.md); `android/key.properties` is not committed.

**TR** — Anahtarlar derleme anında verilir ve depoya yazılmaz. Anahtar verilmezse uygulama yerel/mock verilerle açılır. Release imzalama adımları [`ANDROID_SIGNING_RUNBOOK.md`](ANDROID_SIGNING_RUNBOOK.md) dosyasındadır; `android/key.properties` depoya eklenmez.

## Security / Güvenlik

- `service_role` is used only inside Edge Functions. / `service_role` yalnızca Edge Function'larda kullanılır.
- `.env*` files, signing files (`*.jks`, `key.properties`) and Firebase config files are git-ignored. / `.env*`, imza dosyaları ve Firebase yapılandırma dosyaları depoya eklenmez.
- Vulnerability reports: [`SECURITY.md`](SECURITY.md). / Güvenlik bildirimi: [`SECURITY.md`](SECURITY.md).

## Development Approach / Geliştirme Yaklaşımı

**EN** — Built by Fatih Kartal using AI-assisted engineering workflows: AI coding assistants were used for planning, implementation and code review, alongside automated tests and CI.

**TR** — Fatih Kartal tarafından yapay zekâ destekli geliştirme süreçleriyle geliştirildi: planlama, kodlama ve kod incelemede yapay zekâ kodlama asistanları; bunun yanında otomatik testler ve CI kullanıldı.

## License / Lisans

**Proprietary / All rights reserved.** The source code, content and assets may not be copied, redistributed, modified or used commercially without the copyright holder's permission (Fatih Kartal / futurebotcu), even though the repository is public. Full text: [`LICENSE`](LICENSE).

Kaynak kod, içerik ve varlıklar, depo public olsa bile telif hakkı sahibinin (Fatih Kartal / futurebotcu) izni olmadan kopyalanamaz, dağıtılamaz, değiştirilemez veya ticari olarak kullanılamaz.

Third-party components remain under their own licenses — see [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md) and [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md). / Üçüncü taraf bileşenler kendi lisanslarına tabidir.
