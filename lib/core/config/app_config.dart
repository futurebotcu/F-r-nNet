/// Build-time configuration.
///
/// Anahtarlar `--dart-define=SUPABASE_URL=…` / `--dart-define=SUPABASE_ANON_KEY=…`
/// ile geçirilir. DEBUG/test: anahtar yoksa [supabaseEnabled] false döner ve
/// uygulama local/mock moduna düşer (geliştirme kolaylığı).
/// RELEASE: anahtar eksikse sessiz mock fallback YOKTUR — [releaseConfigError]
/// hata döndürür, `main` uygulamayı başlatmaz (fail-fast) ve Gradle release
/// task'ı dart-define eksikse build'i durdurur.
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get supabaseEnabled =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Release build'in production config'i eksik/bozuksa hata kodu döner;
  /// sorun yoksa (veya release değilse) null. Değerler mesaja YAZILMAZ.
  static String? releaseConfigError({
    required bool isRelease,
    String url = supabaseUrl,
    String anonKey = supabaseAnonKey,
  }) {
    if (!isRelease) return null;
    if (url.trim().isEmpty) return 'SUPABASE_URL eksik';
    if (anonKey.trim().isEmpty) return 'SUPABASE_ANON_KEY eksik';
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'SUPABASE_URL geçersiz (https gerekli)';
    }
    return null;
  }

  /// Social login (Google / Apple) OAuth callback deep link.
  ///
  /// Supabase Auth `redirectTo` parametresine geçer. Provider sayfası
  /// (Google/Apple) tamamlandıktan sonra browser bu URL'e döner; Android
  /// `AndroidManifest.xml` intent-filter, iOS `Info.plist` CFBundleURLTypes
  /// bu scheme'i yakalar ve Supabase SDK session'ı oluşturur.
  ///
  /// Manuel setup gereksinimleri için bkz. GOOGLE_APPLE_AUTH_V1_REPORT.md.
  static const String authRedirectUrl = 'firinnet://auth-callback';

  /// Google Play / GitHub Pages legal URLs.
  ///
  /// Özel domain'e geçmeden, Pages `docs/` köküyle servis edilen mevcut
  /// adresler kullanılır. Uygulama içindeki dış legal linkler bu tek noktadan
  /// yönetilir.
  static const String privacyPolicyUrl =
      'https://futurebotcu.github.io/F-r-nNet/privacy/';
  static const String accountDeletionUrl =
      'https://futurebotcu.github.io/F-r-nNet/account-deletion/';
}
