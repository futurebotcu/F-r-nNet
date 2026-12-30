import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_strings.dart';
import '../../features/bakery_panel/calculators/screens/bakers_percentage_screen.dart';
import '../../features/bakery_panel/calculators/screens/batch_value_screen.dart';
import '../../features/bakery_panel/calculators/screens/calculators_hub_screen.dart';
import '../../features/bakery_panel/calculators/screens/cost_profit_screen.dart';
import '../../features/bakery_panel/calculators/screens/daily_close_screen.dart';
import '../../features/bakery_panel/calculators/screens/dealer_profit_screen.dart';
import '../../features/bakery_panel/calculators/screens/dough_water_ratio_screen.dart';
import '../../features/bakery_panel/calculators/screens/dough_yield_calculator_screen.dart';
import '../../features/bakery_panel/calculators/screens/evening_discount_screen.dart';
import '../../features/bakery_panel/calculators/screens/fermentation_time_screen.dart';
import '../../features/bakery_panel/calculators/screens/fixed_cost_screen.dart';
import '../../features/bakery_panel/calculators/screens/flat_deal_screen.dart';
import '../../features/bakery_panel/calculators/screens/flour_price_hike_screen.dart';
import '../../features/bakery_panel/calculators/screens/free_goods_screen.dart';
import '../../features/bakery_panel/calculators/screens/labor_index_screen.dart';
import '../../features/bakery_panel/calculators/screens/master_earnings_screen.dart';
import '../../features/bakery_panel/calculators/screens/morning_production_planner_screen.dart';
import '../../features/bakery_panel/calculators/screens/oven_capacity_screen.dart';
import '../../features/bakery_panel/calculators/screens/oven_energy_screen.dart';
import '../../features/bakery_panel/calculators/screens/overtime_pay_screen.dart';
import '../../features/bakery_panel/calculators/screens/pack_convert_screen.dart';
import '../../features/bakery_panel/calculators/screens/price_update_screen.dart';
import '../../features/bakery_panel/calculators/screens/recipe_cost_detail_screen.dart';
import '../../features/bakery_panel/calculators/screens/recipe_scaler_screen.dart';
import '../../features/bakery_panel/calculators/screens/sack_to_bread_screen.dart';
import '../../features/bakery_panel/calculators/screens/stock_runway_screen.dart';
import '../../features/bakery_panel/calculators/screens/tip_split_screen.dart';
import '../../features/bakery_panel/calculators/screens/waste_loss_screen.dart';
import '../../features/bakery_panel/calculators/screens/water_temperature_screen.dart';
import '../../features/bakery_panel/calculators/screens/weight_change_screen.dart';
import '../../features/bakery_panel/screens/bakery_panel_screen.dart';
import '../../features/bakery_panel/screens/end_of_day_screen.dart';
import '../../features/bakery_panel/screens/production_entry_screen.dart';
import '../../features/bakery_panel/screens/recipe_detail_screen.dart';
import '../../features/bakery_panel/screens/recipe_editor_screen.dart';
import '../../features/bakery_panel/screens/recipes_list_screen.dart';
import '../../features/bakery_panel/screens/report_screen.dart';
import '../../features/bakery_panel/screens/waste_entry_screen.dart';
import '../../features/dashboard/screens/app_shell.dart';
import '../../features/dashboard/screens/role_dashboard_screen.dart';
import '../../features/dealers/screens/add_dealer_screen.dart';
import '../../features/dealers/screens/add_driver_screen.dart';
import '../../features/dealers/screens/dealer_adjustment_form_screen.dart';
import '../../features/dealers/screens/dealer_delivery_form_screen.dart';
import '../../features/dealers/screens/dealer_detail_screen.dart';
import '../../features/dealers/screens/dealer_transaction_history_screen.dart';
import '../../features/dealers/screens/dealer_end_of_day_tab_screen.dart';
import '../../features/dealers/screens/dealer_payment_form_screen.dart';
import '../../features/dealers/screens/dealer_range_report_screen.dart';
import '../../features/dealers/screens/dealer_return_form_screen.dart';
import '../../features/dealers/screens/dealer_share_screen.dart';
import '../../features/dealers/screens/dealer_shell_screen.dart';
import '../../features/dealers/screens/driver_assign_dealers_screen.dart';
import '../../features/dealers/screens/driver_dealer_detail_screen.dart';
import '../../features/dealers/screens/driver_general_summary_screen.dart';
import '../../features/dealers/screens/driver_scoped_dealer_shell.dart';
import '../../features/dealers/screens/driver_list_screen.dart';
import '../../features/dealers/widgets/patron_driver_guard.dart';
import '../../features/debt_expense/screens/debt_expense_shell_screen.dart';
import '../../features/dealers/screens/wholesale_customers_screen.dart';
import '../../features/auth/screens/auth_entry_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/branches/screens/add_branch_staff_screen.dart';
import '../../features/branches/screens/branch_detail_screen.dart';
import '../../features/branches/screens/branch_form_screen.dart';
import '../../features/branches/screens/branch_management_screen.dart';
import '../../features/branches/screens/my_branch_screen.dart';
import '../../features/branches/widgets/patron_branch_guard.dart';
import '../../features/auth/screens/role_select_screen.dart';
import '../../features/partners/screens/partner_business_application_screen.dart';
import '../../features/partners/screens/partner_business_detail_screen.dart';
import '../../features/partners/screens/partner_businesses_screen.dart';
import '../../features/legal/screens/account_deletion_screen.dart';
import '../../features/legal/screens/community_guidelines_screen.dart';
import '../../features/legal/screens/privacy_screen.dart';
import '../../features/legal/screens/terms_screen.dart';
import '../../features/profile/models/bakery_profile.dart' as profile_models;
import '../../features/worker/screens/job_seek_post_form_screen.dart';
import '../../features/worker/screens/job_seek_posts_screen.dart';
import '../../features/worker/screens/worker_experiences_screen.dart';
import '../../features/worker/screens/worker_profile_screen.dart';
import '../../features/dealers/models/dealer.dart' as dealer_models;
import '../../features/feed/models/post_type.dart';
import '../../features/community/screens/community_screen.dart';
import '../../features/listings/screens/listings_screen.dart';
import '../../features/social/composer/social_composer_page.dart';
import '../../features/social/post/social_post_edit_page.dart';
import '../../features/social/stories/story_create_page.dart';
import '../../features/social/stories/story_viewer_page.dart';
import '../../features/social_groups/screens/group_create_screen.dart';
import '../../features/social_groups/screens/group_detail_screen.dart';
import '../../features/jobs/screens/job_offer_form_screen.dart';
import '../../features/marketplace/screens/market_listing_form_screen.dart';
import '../../features/marketplace/screens/marketplace_detail_screen.dart';
import '../../features/b2b_market/screens/b2b_shell_screen.dart';
import '../../features/b2b_market/screens/buyer/buyer_quote_detail_screen.dart';
import '../../features/b2b_market/screens/detail/b2b_campaign_detail_screen.dart';
import '../../features/b2b_market/screens/detail/b2b_product_detail_screen.dart';
import '../../features/b2b_market/screens/detail/b2b_store_detail_screen.dart';
import '../../features/b2b_market/screens/supplier/forms/supplier_campaign_form_screen.dart';
import '../../features/b2b_market/screens/supplier/forms/supplier_product_form_screen.dart';
import '../../features/b2b_market/screens/supplier/forms/supplier_store_edit_screen.dart';
import '../../features/messages/screens/messages_list_screen.dart';
import '../../features/messaging/screens/chat_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/onboarding/screens/onboarding_intro_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/onboarding/screens/splash_screen.dart';
import '../../features/profile/screens/create_profile_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/professional_cv_screen.dart';
import '../../features/academy/screens/academy_page.dart';
import '../../features/social/profile/profile_page.dart';
import '../../features/social/profile/user_list_page.dart';
import '../../features/safety/screens/blocked_users_screen.dart';
import '../../features/settings/screens/about_screen.dart';
import '../../features/settings/screens/data_info_screen.dart';
import '../../features/settings/screens/support_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class AppRoutes {
  const AppRoutes._();

  static const String splash = '/';
  static const String onboarding =
      '/onboarding'; // legacy alias — Splash artık /auth'a gider
  // Faz 2 Pass 3 — 3 sayfalık intro onboarding (ilk açılış değer anlatımı).
  static const String intro = '/intro';
  static const String authEntry = '/auth';
  static const String roleSelect = '/auth/role-select';
  static const String forgotPassword = '/auth/forgot';
  static const String login = '/login';
  static const String createProfile = '/profile/create';

  // V1.3.5 — Yasal metin route'ları
  static const String legalTerms = '/legal/terms';
  static const String legalPrivacy = '/legal/privacy';
  // Google-only auth + legal/support batch — yeni yasal ekranlar.
  static const String legalCommunity = '/legal/community';
  static const String legalAccountDeletion = '/legal/account-deletion';

  // V1.4 — Ayarlar menüsü (gear icon → /settings)
  static const String settings = '/settings';
  static const String settingsAbout = '/settings/about';
  static const String settingsDataInfo = '/settings/data-info';
  // UGC Safety V1 — engellenen kullanıcılar (tek toplu unblock yüzeyi).
  static const String settingsBlocked = '/settings/blocked';
  // Destek ve Yardım (SSS + mailto).
  static const String settingsSupport = '/settings/support';

  // V1 P1-D — Uygulama içi bildirimler.
  static const String notifications = '/notifications';

  // Ana tablar (Navigation IA Sprint sonrası):
  // Topluluk · Pazar · İlanlar · Mesajlar · Panel
  static const String community = '/community';
  static const String pazar = '/pazar';

  /// Pazar shell'inde belirli sekmeyi açar (`?tab=`). Tedarikçi:
  /// magazam · urunler · kampanyalar · talepler; alıcı: urunler · kampanyalar ·
  /// tedarikciler · tekliflerim. Bilinmeyen değer → ilk sekme.
  static String pazarTab(String tab) => '/pazar?tab=$tab';
  static const String pazarTabStore = 'magazam';
  static const String pazarTabRequests = 'talepler';
  // B2B Pazar — Tedarikçi Mağazam yönetim formları (shell dışı, full-screen).
  static const String b2bProductNew = '/pazar/magazam/urun-ekle';
  static const String b2bCampaignNew = '/pazar/magazam/kampanya-ekle';
  static const String b2bStoreEdit = '/pazar/magazam/duzenle';
  static String b2bQuoteDetail(String id) => '/pazar/tekliflerim/$id';
  static String b2bProductDetail(String id) => '/pazar/urun/$id';
  static String b2bCampaignDetail(String id) => '/pazar/kampanya/$id';
  static String b2bStoreDetail(String id) => '/pazar/tedarikciler/$id';
  static String b2bProductEdit(String id) => '/pazar/magazam/urun/$id/duzenle';
  static String b2bCampaignEdit(String id) =>
      '/pazar/magazam/kampanya/$id/duzenle';
  static const String listings = '/ilanlar';
  static const String panel = '/panel';
  static const String profile = '/profile';

  // Legacy tab route'ları — geriye dönük uyumluluk için redirect olarak
  // korunur (eski deeplink / iç çağrı kırılmaz):
  //   /feed   → /community
  //   /groups → /community?seg=groups
  //   /jobs   → /ilanlar
  //   /market → /ilanlar?seg=isyeri  (marketplace İlanlar altında İş yeri/Ekipman)
  static const String feed = '/feed';
  static const String market = '/market';
  static const String jobs = '/jobs';

  /// Unified Professional CV Center — profil içinde tek mesleki CV düzenleme
  /// merkezi (bio + son durum + CV kayıtları + görünürlük + CV'den ilan).
  static const String professionalCv = '/profile/cv';

  // Fırın Paneli — Ticari rol için "/panel" altına nested giriş.
  // Eski "/panel" Fırın Paneli'ydi; rol bazlı dashboard'a taşındı,
  // Ticari kart üzerinden push ile bu route'a giriliyor.
  static const String bakeryPanel = '/panel/bakery';

  // Üretim Yönetimi sub-routes
  // Reçete Kütüphanesi — list/new/detail.
  // Legacy /panel/recipe alias olarak [recipes]'e yönlenir (router redirect).
  static const String recipes = '/recipes';
  static const String recipeNew = '/recipes/new';
  static const String recipe = '/panel/recipe'; // legacy alias
  static const String production = '/panel/production';
  static const String dealer = '/panel/dealer'; // legacy V1 — kullanılmıyor
  static const String waste = '/panel/waste';
  static const String endOfDay = '/panel/end-of-day';
  static const String report = '/panel/report';

  // Borç & Gider Defteri mini-app (ticari/fırın kullanıcı).
  static const String debtExpense = '/debt-expense';

  // Eski Paketler rotası — yalnız Panel yönlendirmesi (ücretsiz platform).
  static const String plans = '/plans';

  // Bayi Yönetimi sub-routes
  static const String dealers = '/dealers';
  static const String dealerNew = '/dealers/new';
  static String dealerEdit(String id) => '/dealers/$id/edit';
  static String dealerHistory(String id) => '/dealers/$id/history';
  // Şube Yönetimi mini app (V1) — ticari yönetim + bireysel Şube İşlerim.
  static const String branches = '/branches';
  static const String branchNew = '/branches/new';
  static const String branchStaffNew = '/branches/staff/new';
  static String branchDetail(String id) => '/branches/$id';
  static const String myBranch = '/my-branch';
  // Şoförler (Sprint 2 — patron-side yönetim).
  static const String dealerDrivers = '/dealers/drivers';
  static const String dealerDriverNew = '/dealers/drivers/new';
  static const String dealerDriversSummary = '/dealers/drivers/summary';
  static String dealerDriver(String id) => '/dealers/drivers/$id';
  static String dealerDriverAssign(String id) => '/dealers/drivers/$id/assign';
  // Sprint 3 — şoför read-only bayi detayı.
  static String driverDealerDetail(String id) => '/dealers/assigned/$id';
  // Gün Sonu artık ayrı alt-tab değil; Raporlar içinden push edilir.
  static const String dealerEndOfDay = '/dealers/end-of-day';
  // Sprint 3 — Date-range metrics report screen.
  // Quality Patch v2: opsiyonel `period` query param — Raporlar tab'ından
  // gelirken seçili periyodu transfer eder (`last30Days` / `thisMonth`).
  // Eşleşmeyen veya boş değerlerde DealerRangeReportScreen kendi default'ına
  // (`last30Days`) düşer.
  static String dealerReport(String id, {String? period}) {
    if (period == null || period.isEmpty) return '/dealers/$id/report';
    return '/dealers/$id/report?period=$period';
  }

  // Modüler hesaplama merkezi — /calculator hub, araçlar alt route'larda.
  static const String calculator = '/calculator';
  static const String calculatorDough = '/calculator/dough';
  // Ortak modüller.
  static const String calculatorMorningPlan = '/calculator/morning-plan';
  static const String calculatorWaterRatio = '/calculator/water-ratio';
  static const String calculatorSackBread = '/calculator/sack-bread';
  static const String calculatorBakersPercent = '/calculator/bakers-percent';
  static const String calculatorRecipeScale = '/calculator/recipe-scale';
  static const String calculatorStockRunway = '/calculator/stock-runway';
  static const String calculatorBatchValue = '/calculator/batch-value';
  // Çalışan modülü.
  static const String calculatorWaterTemp = '/calculator/water-temp';
  // Patron modülleri.
  static const String calculatorCostProfit = '/calculator/cost-profit';
  static const String calculatorFlourHike = '/calculator/flour-hike';
  static const String calculatorOvenEnergy = '/calculator/oven-energy';
  static const String calculatorFreeGoods = '/calculator/free-goods';
  static const String calculatorEveningDiscount =
      '/calculator/evening-discount';
  static const String calculatorPriceUpdate = '/calculator/price-update';
  static const String calculatorDealerProfit = '/calculator/dealer-profit';
  static const String calculatorFixedCost = '/calculator/fixed-cost';
  static const String calculatorWasteLoss = '/calculator/waste-loss';
  // Final tamamlama paketi — ortak.
  static const String calculatorWeightChange = '/calculator/weight-change';
  static const String calculatorPackConvert = '/calculator/pack-convert';
  // Final tamamlama paketi — çalışan (bireysel).
  static const String calculatorFermentation = '/calculator/fermentation-time';
  static const String calculatorOvertimePay = '/calculator/overtime-pay';
  // Final tamamlama paketi — patron (ticari).
  static const String calculatorRecipeCostDetail =
      '/calculator/recipe-cost-detail';
  static const String calculatorFlatDeal = '/calculator/flat-deal';
  static const String calculatorOvenCapacity = '/calculator/oven-capacity';
  static const String calculatorLaborIndex = '/calculator/labor-index';
  static const String calculatorMasterEarnings = '/calculator/master-earnings';
  static const String calculatorTipSplit = '/calculator/tip-split';
  static const String calculatorDailyClose = '/calculator/daily-close';

  // V1.2: Bireysel (Usta) panel route'ları
  static const String workerProfile = '/worker/profile';

  // V1 Social S1 — Public profile by user id (any user). Bottom nav profile
  // tab path'i (`/profile`) own-only; bu path başkasının profilini görmek
  // için. Yol kısa (`/u/:userId`) — gelecekte share URL şablonu için iyi.
  static const String userPublicProfile = '/u';

  // FırınNet Akademi — tüm Akademi bot içeriklerinin toplu profil sayfası.
  static const String academy = '/academy';

  // V1 Donor-First Social Rebuild — yeni composer ekranı (post oluşturma).
  // SocialFeedPage'deki FAB bu route'a push eder.
  static const String socialComposer = '/social/composer';

  // V2 Social Core — donor `AppRoutes.postEdit` muadili. Owner-only edit
  // ekranı; SocialPostCard ⋮ menüsünden "Düzenle" push eder.
  static const String socialPostEdit = '/social/post';
  static String socialPostEditFor(String postId) =>
      '$socialPostEdit/$postId/edit';

  // V2 Social Core Commit 2 — story create + viewer (donor
  // `AppRoutes.createStories` + `AppRoutes.stories` muadili).
  static const String storyCreate = '/social/stories/create';
  static const String storyViewer = '/social/stories/viewer';
  static const String workerExperiences = '/worker/experiences';
  static const String jobSeek = '/worker/job-seek';
  static const String jobSeekNew = '/worker/job-seek/new';

  // V1.2: Toptancı müşteri yönetimi (dealers altyapısını paylaşır)
  static const String wholesaleCustomers = '/wholesale/customers';
  static const String wholesaleCustomerNew = '/wholesale/customers/new';

  // Sosyal gruplar (V1)
  static const String groups = '/groups';
  static const String groupCreate = '/groups/create';

  // V1 — Job offer ("Usta Arıyor / İş Veriyorum") ilanları
  static const String jobOfferNew = '/jobs/offers/new';
  static String jobOfferEdit(String id) => '/jobs/offers/$id/edit';

  // V1 — Marketplace ilanları
  static const String marketListingNew = '/market/listings/new';
  static String marketListingDetail(String id) => '/market/listings/$id';
  static String marketListingEdit(String id) => '/market/listings/$id/edit';

  // V1 — Job messaging (job_conversations + job_messages)
  static const String messages = '/messages';
  static String conversation(String id) => '/messages/$id';

  // Anlaşmalı İş Yerleri V1 — tüm roller için dizin + destek başvurusu.
  static const String partners = '/partners';
  static const String partnersApply = '/partners/apply';
  static String partnerDetail(String id) => '/partners/$id';
}

/// Push notification tap handling — terminated/background bildirime tıklanınca
/// route'a gitmek için global router referansı. createRouter() bunu set eder.
GoRouter? appRouter;

/// FN-AUDIT-008 — gerçek oturum (auth) gerektiren korumalı route prefix'leri.
/// Yalnız sahip/ticari YÖNETİM yüzeyleri; guest/public BROWSE yüzeyleri
/// (`/feed`, `/community`, `/pazar` (vitrin), `/ilanlar`, `/legal`, `/auth`,
/// `/u/:id`) KORUNMAZ → guest akışı bozulmaz. `/pazar/magazam` korunur ama
/// `/pazar` (vitrin) korunmaz.
const List<String> kAuthRequiredPrefixes = <String>[
  '/panel',
  '/dealers',
  '/debt-expense',
  '/pazar/magazam',
  '/wholesale',
  // Anlaşmalı İş Yerleri: anon'un DB erişimi tamamen kapalı (RLS) — guest'e
  // kırık ekran yerine auth girişine yönlendirilir.
  '/partners',
];

/// [location] korumalı bir prefix altında mı? Query string yok sayılır;
/// prefix sınırı `==` veya `'$prefix/'` ile (yan-eşleşme yok).
bool routeRequiresAuth(String location) {
  final path = location.split('?').first;
  for (final p in kAuthRequiredPrefixes) {
    if (path == p || path.startsWith('$p/')) return true;
  }
  return false;
}

/// [isAuthed]: gerçek oturum var mı (guest sayılmaz). Local mod
/// (`supabaseEnabled=false`) çağıran tarafta `true` döndürülerek enforcement
/// kapatılır (demo/test bozulmaz). `null` ise guard tamamen devre dışı.
GoRouter createRouter({bool Function()? isAuthed}) {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    // Bilinmeyen/bozuk route (eski bildirim linki vb.): İngilizce varsayılan
    // hata sayfası yerine Türkçe, ana akışa dönüşlü ekran.
    errorBuilder: (context, state) => const RouteNotFoundScreen(),
    redirect: (context, state) {
      if (isAuthed == null) return null;
      if (routeRequiresAuth(state.matchedLocation) && !isAuthed()) {
        return AppRoutes.authEntry;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(
        // Legacy mock onboarding — V1.3'te boot landing /auth'a taşındı.
        // Backward compat için ekran korunuyor (Supabase-off senaryosunda da
        // splash artık /auth'a gidiyor; bu route hâlâ tanımlı kalıyor).
        path: AppRoutes.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        // Faz 2 Pass 3 — 3 sayfalık intro onboarding (Splash ilk açılışta yönlendirir).
        path: AppRoutes.intro,
        builder: (_, __) => const OnboardingIntroScreen(),
      ),
      GoRoute(
        path: AppRoutes.authEntry,
        builder: (_, __) => const AuthEntryScreen(),
      ),
      GoRoute(
        path: AppRoutes.roleSelect,
        builder: (_, __) => const RoleSelectScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.legalTerms,
        builder: (_, __) => const TermsScreen(),
      ),
      GoRoute(
        path: AppRoutes.legalPrivacy,
        builder: (_, __) => const PrivacyScreen(),
      ),
      GoRoute(
        path: AppRoutes.legalCommunity,
        builder: (_, __) => const CommunityGuidelinesScreen(),
      ),
      GoRoute(
        path: AppRoutes.legalAccountDeletion,
        builder: (_, __) => const AccountDeletionScreen(),
      ),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.createProfile,
        builder: (_, state) {
          final roleKey = state.uri.queryParameters['role'];
          final account = _accountTypeFromKey(roleKey);
          return CreateProfileScreen(initialAccountType: account);
        },
      ),

      // Ana shell + tab'lar (Topluluk · Pazar · İlanlar · Mesajlar · Panel).
      ShellRoute(
        builder: (_, __, child) => AppShell(child: child),
        routes: <RouteBase>[
          GoRoute(
            // Topluluk = Feed (Genel Akış) + Gruplar segmentli.
            path: AppRoutes.community,
            pageBuilder: (_, state) {
              final seg = state.uri.queryParameters['seg'];
              return _noTransition(
                state,
                CommunityScreen(initialSegment: seg == 'groups' ? 1 : 0),
              );
            },
          ),
          GoRoute(
            // Pazar = B2B native modül: rol profilden çözülür (tedarikçi /
            // alıcı), 4+4 sekme, Supabase repo. `?tab=` ile belirli sekme
            // (Panel hızlı işlemleri: magazam / talepler).
            path: AppRoutes.pazar,
            pageBuilder: (_, state) => _noTransition(
              state,
              B2bShellScreen(initialTab: state.uri.queryParameters['tab']),
            ),
          ),
          GoRoute(
            // İlanlar = Eleman (jobs) + İş yeri + Ekipman (marketplace).
            path: AppRoutes.listings,
            pageBuilder: (_, state) {
              final seg = state.uri.queryParameters['seg'];
              final initial = seg == 'isyeri'
                  ? 1
                  : seg == 'ekipman'
                  ? 2
                  : 0;
              return _noTransition(
                state,
                ListingsScreen(initialSegment: initial),
              );
            },
          ),
          GoRoute(
            // Mesajlar — alt nav'a çıktı (eskiden Panel içinden full-screen).
            // /messages/:id (ChatScreen) shell DIŞINDA full-screen kalır.
            path: AppRoutes.messages,
            pageBuilder: (_, state) =>
                _noTransition(state, const MessagesListScreen()),
          ),
          GoRoute(
            path: AppRoutes.panel,
            pageBuilder: (_, state) =>
                _noTransition(state, const RoleDashboardScreen()),
          ),
        ],
      ),

      // Legacy tab route'ları → yeni kapsayıcılara redirect (geriye dönük
      // uyumluluk; eski deeplink/iç çağrı kırılmaz). /market/listings/:id gibi
      // alt route'lar AYRI GoRoute'lardır, bu redirect'lerden etkilenmez.
      GoRoute(path: AppRoutes.feed, redirect: (_, __) => AppRoutes.community),
      GoRoute(
        path: AppRoutes.groups,
        redirect: (_, __) => '${AppRoutes.community}?seg=groups',
      ),
      GoRoute(path: AppRoutes.jobs, redirect: (_, __) => AppRoutes.listings),
      GoRoute(
        path: AppRoutes.market,
        redirect: (_, __) => '${AppRoutes.listings}?seg=isyeri',
      ),

      // Fırın Paneli — Ticari kart push'u; shell üstünde tam ekran.
      GoRoute(
        path: AppRoutes.bakeryPanel,
        builder: (_, __) => const BakeryPanelScreen(),
      ),

      // B2B Pazar — Alıcı teklif detayı (full-screen push).
      GoRoute(
        path: '/pazar/tekliflerim/:id',
        builder: (_, state) =>
            BuyerQuoteDetailScreen(quoteRequestId: state.pathParameters['id']!),
      ),

      // B2B Pazar — ürün / kampanya / mağaza detay (full-screen push).
      GoRoute(
        path: '/pazar/urun/:id',
        builder: (_, state) =>
            B2bProductDetailScreen(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/pazar/kampanya/:id',
        builder: (_, state) =>
            B2bCampaignDetailScreen(campaignId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/pazar/tedarikciler/:id',
        builder: (_, state) =>
            B2bStoreDetailScreen(storeId: state.pathParameters['id']!),
      ),

      // B2B Pazar — Tedarikçi Mağazam yönetim formları (full-screen push).
      GoRoute(
        path: AppRoutes.b2bProductNew,
        builder: (_, __) => const SupplierProductFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.b2bCampaignNew,
        builder: (_, __) => const SupplierCampaignFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.b2bStoreEdit,
        builder: (_, __) => const SupplierStoreEditScreen(),
      ),
      GoRoute(
        path: '/pazar/magazam/urun/:id/duzenle',
        builder: (_, state) =>
            SupplierProductFormScreen(productId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/pazar/magazam/kampanya/:id/duzenle',
        builder: (_, state) =>
            SupplierCampaignFormScreen(campaignId: state.pathParameters['id']),
      ),

      // Profile — bottom nav'dan çıkarıldı ama route geriye dönük uyumluluk
      // için korunuyor (Feed header avatar tap'iyle full-screen push olarak
      // açılır; ana ekran tab'ı değil).
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),

      // V1 Social F2 — Donor-first SocialProfilePage (`/u/:userId`).
      // (V2 Commit 4 cleanup — eski PublicProfileScreen tamamen silindi.)
      GoRoute(
        path: '${AppRoutes.userPublicProfile}/:userId',
        builder: (_, state) =>
            SocialProfilePage(userId: state.pathParameters['userId']!),
      ),
      // FırınNet Akademi — bot içerikleri toplu sayfası.
      GoRoute(path: AppRoutes.academy, builder: (_, __) => const AcademyPage()),
      // F2 — Followers list (`/u/:userId/followers`).
      GoRoute(
        path: '${AppRoutes.userPublicProfile}/:userId/followers',
        builder: (_, state) => SocialUserListPage(
          userId: state.pathParameters['userId']!,
          kind: UserListKind.followers,
        ),
      ),
      // F2 — Following list (`/u/:userId/following`).
      GoRoute(
        path: '${AppRoutes.userPublicProfile}/:userId/following',
        builder: (_, state) => SocialUserListPage(
          userId: state.pathParameters['userId']!,
          kind: UserListKind.following,
        ),
      ),

      // V1 Donor-First Social Rebuild — composer ayrı tam ekran route.
      // SocialFeedPage'deki FAB bu route'a push eder.
      // (V2 Commit 4 cleanup — eski FeedComposer tamamen silindi.)
      GoRoute(
        path: AppRoutes.socialComposer,
        // Feed Premium Sprint — inline panelden gelen `?media=` ve `?type=`
        // query param'ları composer'a iletilir; medya picker otomatik açılır,
        // tür ön-seçili gelir (her ikisi de null = klasik manuel akış).
        builder: (_, state) {
          final typeParam = state.uri.queryParameters['type'];
          return SocialComposerPage(
            initialMedia: ComposerMediaIntent.fromQuery(
              state.uri.queryParameters['media'],
            ),
            initialType: typeParam == null
                ? null
                : PostTypeMeta.fromPersistKey(typeParam),
          );
        },
      ),

      // V2 Social Core — Post edit ekranı (donor `AppRoutes.postEdit`).
      // SocialPostCard ⋮ menüsünden "Düzenle" push eder; owner-only.
      GoRoute(
        path: '${AppRoutes.socialPostEdit}/:postId/edit',
        builder: (_, state) =>
            SocialPostEditPage(postId: state.pathParameters['postId']!),
      ),

      // V2 Social Core Commit 2 — story create + viewer.
      GoRoute(
        path: AppRoutes.storyCreate,
        builder: (_, __) => const SocialStoryCreatePage(),
      ),
      GoRoute(
        path: AppRoutes.storyViewer,
        builder: (_, state) {
          final ownerId = state.uri.queryParameters['ownerId'] ?? '';
          return SocialStoryViewerPage(ownerId: ownerId);
        },
      ),

      // V1.4 — Ayarlar menüsü. Profile gear icon push'u ile açılır;
      // bottom nav tab değil, shell üstünde full-screen.
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsAbout,
        builder: (_, __) => const AboutScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsSupport,
        builder: (_, __) => const SupportScreen(),
      ),
      // Ücretsiz platform: Paketler ekranı kaldırıldı. Eski bildirim/derin
      // bağlantılar boş sayfaya düşmesin diye Panel'e yönlenir.
      GoRoute(path: AppRoutes.plans, redirect: (_, __) => AppRoutes.panel),
      GoRoute(
        path: AppRoutes.settingsDataInfo,
        builder: (_, __) => const DataInfoScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsBlocked,
        builder: (_, __) => const BlockedUsersScreen(),
      ),

      // V1 P1-D — Bildirimler ekranı.
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),

      // Üretim Yönetimi alt ekranları (shell dışında, tam ekran).
      // Reçete Kütüphanesi (V1.1) — list/new/detail/edit
      GoRoute(
        path: AppRoutes.recipes,
        builder: (_, __) => const RecipesListScreen(),
      ),
      GoRoute(
        path: AppRoutes.recipeNew,
        builder: (_, __) => const RecipeEditorScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.recipes}/:id',
        builder: (_, state) =>
            RecipeDetailScreen(recipeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.recipes}/:id/edit',
        builder: (_, state) =>
            RecipeEditorScreen(recipeId: state.pathParameters['id']!),
      ),
      // Legacy alias — eski /panel/recipe çağrılarını yeni listeye redirect.
      GoRoute(path: AppRoutes.recipe, redirect: (_, __) => AppRoutes.recipes),
      GoRoute(
        path: AppRoutes.production,
        builder: (_, __) => const ProductionEntryScreen(),
      ),
      GoRoute(
        // V1.3.3 — Legacy /panel/dealer route'u artık /dealers'a redirect.
        // Eski deeplink'ler (eski build / paylaşılan link) bozulmadan yeni
        // bayi paneline yönlenir; guest user için StateError leak'i engellenir.
        path: AppRoutes.dealer,
        redirect: (_, __) => AppRoutes.dealers,
      ),
      GoRoute(
        path: AppRoutes.waste,
        builder: (_, __) => const WasteEntryScreen(),
      ),
      GoRoute(
        path: AppRoutes.endOfDay,
        builder: (_, __) => const EndOfDayScreen(),
      ),
      GoRoute(path: AppRoutes.report, builder: (_, __) => const ReportScreen()),

      // Bayi Defteri mini-app shell (Sprint 6A). Eski DealerListScreen
      // shell'in "Bayiler" tab'ına embedlenir; tüm alt-route'lar
      // (`/dealers/:id`, `/dealers/:id/delivery` vs.) dokunulmadan kalır.
      GoRoute(
        path: AppRoutes.dealers,
        builder: (_, __) => const DealerShellScreen(),
      ),
      GoRoute(
        // Borç & Gider Defteri mini-app (shell + 5 tab, full-screen).
        path: AppRoutes.debtExpense,
        builder: (_, __) => const DebtExpenseShellScreen(),
      ),
      GoRoute(
        path: AppRoutes.dealerNew,
        builder: (_, __) => const AddDealerScreen(),
      ),
      // Şube Yönetimi (V1) — literal route'lar ':id'den önce; yönetim
      // yüzeyleri PatronBranchGuard'lı (bireysel deep-link → Şube İşlerim'e
      // düşer, yönetim açılmaz; asıl sınır RLS'te).
      GoRoute(
        path: AppRoutes.branches,
        builder: (_, __) =>
            const PatronBranchGuard(child: BranchManagementScreen()),
      ),
      GoRoute(
        path: AppRoutes.branchNew,
        builder: (_, __) => const PatronBranchGuard(child: BranchFormScreen()),
      ),
      GoRoute(
        path: AppRoutes.branchStaffNew,
        builder: (_, state) => PatronBranchGuard(
          child: AddBranchStaffScreen(
            initialBranchId: state.uri.queryParameters['branch'],
          ),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.branches}/:branchId',
        builder: (_, state) => PatronBranchGuard(
          child: BranchDetailScreen(
            branchId: state.pathParameters['branchId']!,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.myBranch,
        builder: (_, __) => const MyBranchScreen(),
      ),
      // Anlaşmalı İş Yerleri (V1) — literal '/partners/apply' ':id'den ÖNCE
      // kayıtlı (aksi halde ':id' "apply"ı yakalar). Tüm roller erişir;
      // auth guard prefix'i guest'i auth girişine düşürür.
      GoRoute(
        path: AppRoutes.partners,
        builder: (_, __) => const PartnerBusinessesScreen(),
      ),
      GoRoute(
        path: AppRoutes.partnersApply,
        builder: (_, __) => const PartnerBusinessApplicationScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.partners}/:partnerId',
        builder: (_, state) => PartnerBusinessDetailScreen(
          partnerId: state.pathParameters['partnerId']!,
        ),
      ),
      // Şoförler (Sprint 2) — literal '/dealers/drivers*' route'ları
      // '/dealers/:id'den ÖNCE kayıtlı; aksi halde ':id' "drivers"i yakalar.
      // Patron şoför yönetimi route'ları — PatronDriverGuard ile sarılı:
      // bireysel (şoför) deep-link ile gelse bile patron yönetimi açılmaz,
      // güvenli DriverHomeScreen'e düşer. Ticari/toptancı aynen erişir.
      GoRoute(
        path: AppRoutes.dealerDrivers,
        builder: (_, __) => const PatronDriverGuard(child: DriverListScreen()),
      ),
      GoRoute(
        path: AppRoutes.dealerDriverNew,
        builder: (_, __) => const PatronDriverGuard(child: AddDriverScreen()),
      ),
      GoRoute(
        path: AppRoutes.dealerDriversSummary,
        builder: (_, __) =>
            const PatronDriverGuard(child: DriverGeneralSummaryScreen()),
      ),
      GoRoute(
        path: '${AppRoutes.dealerDrivers}/:driverId/assign',
        builder: (_, state) => PatronDriverGuard(
          child: DriverAssignDealersScreen(
            driverId: state.pathParameters['driverId']!,
          ),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.dealerDrivers}/:driverId',
        builder: (_, state) => PatronDriverGuard(
          child: DriverScopedDealerShell(
            driverId: state.pathParameters['driverId']!,
          ),
        ),
      ),
      // Sprint 3 — şoför read-only bayi detayı ('/dealers/assigned/:id').
      GoRoute(
        path: '/dealers/assigned/:id',
        builder: (_, state) =>
            DriverDealerDetailScreen(dealerId: state.pathParameters['id']!),
      ),
      // Gün Sonu — Raporlar içinden push (ayrı alt-tab kaldırıldı).
      GoRoute(
        path: AppRoutes.dealerEndOfDay,
        builder: (_, __) => const DealerEndOfDayTabScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/edit',
        builder: (_, state) =>
            AddDealerScreen(dealerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id',
        builder: (_, state) =>
            DealerDetailScreen(dealerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/history',
        builder: (_, state) => DealerTransactionHistoryScreen(
          dealerId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/delivery',
        builder: (_, state) =>
            DealerDeliveryFormScreen(dealerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/return',
        builder: (_, state) =>
            DealerReturnFormScreen(dealerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/payment',
        builder: (_, state) =>
            DealerPaymentFormScreen(dealerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/share',
        builder: (_, state) =>
            DealerShareScreen(dealerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/adjustment',
        builder: (_, state) =>
            DealerAdjustmentFormScreen(dealerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.dealers}/:id/report',
        builder: (_, state) => DealerRangeReportScreen(
          dealerId: state.pathParameters['id']!,
          initialPeriodKey: state.uri.queryParameters['period'],
        ),
      ),

      // Modüler hesaplama merkezi — /calculator hub, araçlar alt route'larda.
      GoRoute(
        path: AppRoutes.calculator,
        builder: (_, __) => const CalculatorsHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorDough,
        builder: (_, __) => const DoughYieldCalculatorScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorMorningPlan,
        builder: (_, __) => const MorningProductionPlannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorWaterRatio,
        builder: (_, __) => const DoughWaterRatioScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorSackBread,
        builder: (_, __) => const SackToBreadScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorBakersPercent,
        builder: (_, __) => const BakersPercentageScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorRecipeScale,
        builder: (_, __) => const RecipeScalerScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorWaterTemp,
        builder: (_, __) => const WaterTemperatureScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorCostProfit,
        builder: (_, __) => const CostProfitScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorFlourHike,
        builder: (_, __) => const FlourPriceHikeScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorOvenEnergy,
        builder: (_, __) => const OvenEnergyScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorFreeGoods,
        builder: (_, __) => const FreeGoodsScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorEveningDiscount,
        builder: (_, __) => const EveningDiscountScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorStockRunway,
        builder: (_, __) => const StockRunwayScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorBatchValue,
        builder: (_, __) => const BatchValueScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorPriceUpdate,
        builder: (_, __) => const PriceUpdateScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorDealerProfit,
        builder: (_, __) => const DealerProfitScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorFixedCost,
        builder: (_, __) => const FixedCostScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorWasteLoss,
        builder: (_, __) => const WasteLossScreen(),
      ),
      // Final tamamlama paketi — ortak.
      GoRoute(
        path: AppRoutes.calculatorWeightChange,
        builder: (_, __) => const WeightChangeScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorPackConvert,
        builder: (_, __) => const PackConvertScreen(),
      ),
      // Final tamamlama paketi — çalışan (bireysel).
      GoRoute(
        path: AppRoutes.calculatorFermentation,
        builder: (_, __) => const FermentationTimeScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorOvertimePay,
        builder: (_, __) => const OvertimePayScreen(),
      ),
      // Final tamamlama paketi — patron (ticari).
      GoRoute(
        path: AppRoutes.calculatorRecipeCostDetail,
        builder: (_, __) => const RecipeCostDetailScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorFlatDeal,
        builder: (_, __) => const FlatDealScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorOvenCapacity,
        builder: (_, __) => const OvenCapacityScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorLaborIndex,
        builder: (_, __) => const LaborIndexScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorMasterEarnings,
        builder: (_, __) => const MasterEarningsScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorTipSplit,
        builder: (_, __) => const TipSplitScreen(),
      ),
      GoRoute(
        path: AppRoutes.calculatorDailyClose,
        builder: (_, __) => const DailyCloseScreen(),
      ),

      // V1.2 — Bireysel (Usta) panel ekranları
      GoRoute(
        path: AppRoutes.workerProfile,
        builder: (_, __) => const WorkerProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.workerExperiences,
        builder: (_, __) => const WorkerExperiencesScreen(),
      ),
      GoRoute(
        path: AppRoutes.jobSeek,
        builder: (_, __) => const JobSeekPostsScreen(),
      ),
      GoRoute(
        path: AppRoutes.jobSeekNew,
        builder: (_, state) => JobSeekPostFormScreen(
          // CV Center → "İş Arıyorum ilanı aç": meslek/şehir/deneyim/bio
          // prefill state.extra ile geçer. Menüden manuel açılışta extra
          // null → form normal/boş çalışır (mevcut akış korunur).
          prefill: state.extra is JobSeekPrefill
              ? state.extra as JobSeekPrefill
              : null,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.jobSeek}/:id/edit',
        builder: (_, state) =>
            JobSeekPostFormScreen(postId: state.pathParameters['id']!),
      ),

      // Unified Professional CV Center — tek mesleki CV düzenleme merkezi.
      GoRoute(
        path: AppRoutes.professionalCv,
        builder: (_, __) => const ProfessionalCvScreen(),
      ),

      // V1.2 — Toptancı müşteri yönetimi (dealers altyapısı paylaşılır)
      GoRoute(
        path: AppRoutes.wholesaleCustomers,
        builder: (_, __) => const WholesaleCustomersScreen(),
      ),
      GoRoute(
        path: AppRoutes.wholesaleCustomerNew,
        builder: (_, __) => const AddDealerScreen(
          customerType: dealer_models.DealerCustomerType.wholesaleCustomer,
        ),
      ),

      // Sosyal Gruplar — /groups artık ShellRoute içinde tab; create ve
      // detail ekranları shell üstünde full-screen kalır.
      GoRoute(
        path: AppRoutes.groupCreate,
        builder: (_, __) => const GroupCreateScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.groups}/:id',
        builder: (_, state) =>
            GroupDetailScreen(groupId: state.pathParameters['id']!),
      ),

      // V1 — Job offer form (Usta Arıyor) + edit
      GoRoute(
        path: AppRoutes.jobOfferNew,
        builder: (_, __) => const JobOfferFormScreen(),
      ),
      GoRoute(
        path: '/jobs/offers/:id/edit',
        builder: (_, state) =>
            JobOfferFormScreen(postId: state.pathParameters['id']!),
      ),

      // V1 — Market listing form + edit + detail.
      // Path sırası önemli: literal `/new` önce, sonra `/:id/edit` (3 segment),
      // sonra `/:id` (2 segment). Aksi halde `/new` yanlışlıkla `:id` olarak
      // yakalanabilir.
      GoRoute(
        path: AppRoutes.marketListingNew,
        builder: (_, __) => const MarketListingFormScreen(),
      ),
      GoRoute(
        path: '/market/listings/:id/edit',
        builder: (_, state) =>
            MarketListingFormScreen(listingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/market/listings/:id',
        builder: (_, state) =>
            MarketplaceDetailScreen(listingId: state.pathParameters['id']!),
      ),

      // V1 — Messaging routes (tek canlı sistem: generic conversations).
      // /messages -> MessagesListScreen, /messages/:id -> ChatScreen.
      //
      // Sprint E: legacy job-chat yuzeyi (eski job sohbet ekrani + eski
      // legacy route + job-messaging repo/model/provider) emekliye ayrildi.
      // Job/Ilan mesajlasmasi Sprint D'den beri generic sistemden gecer
      // (StartJobConversationSheet -> findOrCreateDirectConversation).
      // job_conversations / job_messages DB tablolari KORUNUR (drop edilmedi);
      // tablo emekliligi ayri bir DB sprintine birakildi.
      //
      // Navigation IA Sprint — /messages artik shell TAB'i (yukarida). Burada
      // yalniz /messages/:id (ChatScreen) full-screen push olarak kalir.
      GoRoute(
        path: '/messages/:id',
        builder: (_, state) =>
            ChatScreen(conversationId: state.pathParameters['id']!),
      ),
    ],
  );
  appRouter = router;
  return router;
}

CustomTransitionPage<void> _noTransition(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (_, __, ___, c) => c,
  );
}

/// `?role=commercial|individual|wholesaler` query parametresinden enum'a
/// güvenli parse. Bilinmeyen veya boşsa null döner (form default'u kullanır).
profile_models.AccountType? _accountTypeFromKey(String? key) {
  switch (key) {
    case 'commercial':
      return profile_models.AccountType.commercial;
    case 'individual':
      return profile_models.AccountType.individual;
    case 'wholesaler':
      return profile_models.AccountType.wholesaler;
    default:
      return null;
  }
}

/// Router hata sayfası (bilinmeyen route) — Türkçe + ana akışa dönüş.
class RouteNotFoundScreen extends StatelessWidget {
  const RouteNotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.brandLemonPale,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.explore_off_rounded,
                  size: 30,
                  color: AppColors.brandInk,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                AppStrings.routeNotFoundTitle,
                key: ValueKey('route_not_found'),
                textAlign: TextAlign.center,
                style: AppTypography.sectionTitle,
              ),
              const SizedBox(height: 6),
              const Text(
                AppStrings.polishRouteNotFoundBody,
                textAlign: TextAlign.center,
                style: AppTypography.body,
              ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => context.go(AppRoutes.feed),
                child: const Text(AppStrings.routeNotFoundCta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
