import 'dart:async';
import 'dart:io';

import 'package:firin_defter/app/theme/app_theme.dart';
import 'package:firin_defter/core/constants/app_strings.dart';
import 'package:firin_defter/core/update/client_update_gate.dart';
import 'package:firin_defter/core/update/client_update_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  group('ClientUpdatePolicy.fromResponse — bilinmeyen her şey ok', () {
    test('null / boş liste / yanlış tip / bilinmeyen durum → ok', () {
      for (final raw in <Object?>[
        null,
        <Object?>[],
        'required',
        42,
        {'status': 'blocked'},
        {'status': null},
        {'status': 'ok', 'store_url': 'https://x'},
      ]) {
        expect(
          ClientUpdatePolicy.fromResponse(raw).status,
          ClientUpdateStatus.ok,
          reason: '$raw',
        );
      }
    });

    test('recommended (nesne ve tek satırlık liste)', () {
      final a = ClientUpdatePolicy.fromResponse({
        'status': 'recommended',
        'store_url': 'https://play.google.com/store/apps/details?id=x',
        'message': '  Yeni sürüm  ',
      });
      expect(a.status, ClientUpdateStatus.recommended);
      expect(a.storeUrl, startsWith('https://'));
      expect(a.message, 'Yeni sürüm');
      final b = ClientUpdatePolicy.fromResponse([
        {'status': 'recommended'},
      ]);
      expect(b.status, ClientUpdateStatus.recommended);
      expect(b.storeUrl, isNull);
    });

    test('https olmayan mağaza bağlantısı atılır', () {
      for (final url in ['http://x', 'javascript:alert(1)', 'market://x']) {
        expect(
          ClientUpdatePolicy.fromResponse({'status': 'required', 'store_url': url})
              .storeUrl,
          isNull,
        );
      }
    });
  });

  group('SupabaseClientUpdateRepository — fail-open', () {
    test('sunucuya ulaşılamazsa ok', () async {
      final client = sb.SupabaseClient('http://127.0.0.1:9', 'anon-key');
      final repo = SupabaseClientUpdateRepository(client);
      final p = await repo.fetch(platform: 'android', build: 4);
      expect(p.status, ClientUpdateStatus.ok);
      await client.dispose();
    });

    test('yanıt gelmezse zaman aşımında ok', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final held = <HttpRequest>[];
      server.listen(held.add); // hiç yanıt vermez
      final client = sb.SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'anon-key',
      );
      final repo = SupabaseClientUpdateRepository(
        client,
        timeout: const Duration(milliseconds: 200),
      );
      final sw = Stopwatch()..start();
      final p = await repo.fetch(platform: 'android', build: 4);
      expect(p.status, ClientUpdateStatus.ok);
      expect(sw.elapsed, lessThan(const Duration(seconds: 3)));
      for (final r in held) {
        unawaited(r.response.close());
      }
      await server.close(force: true);
      await client.dispose();
    });

    test('sunucu hata dönerse (RPC yok / 404) ok', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) {
        r.response
          ..statusCode = 404
          ..headers.contentType = ContentType.json
          ..write('{"code":"PGRST202","message":"not found"}');
        r.response.close();
      });
      final client = sb.SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'anon-key',
      );
      final p = await SupabaseClientUpdateRepository(client)
          .fetch(platform: 'android', build: 4);
      expect(p.status, ClientUpdateStatus.ok);
      await server.close(force: true);
      await client.dispose();
    });
  });

  test('yerel mod (Supabase kapalı): politika her zaman ok', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(
      (await c.read(clientUpdatePolicyProvider.future)).status,
      ClientUpdateStatus.ok,
    );
  });

  group('ClientUpdateGate — kullanıcıyı kilitlemez', () {
    Future<void> pumpGate(WidgetTester tester, ClientUpdatePolicy policy) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clientUpdatePolicyProvider.overrideWith((ref) async => policy),
          ],
          child: MaterialApp(
            // Uygulamanın gerçek teması + gerçek yerleşim (builder, router Overlay'inin üstü).
            theme: AppTheme.lightTheme(),
            builder: (context, child) => ClientUpdateGate(child: child!),
            home: Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const ValueKey('content_button'),
                  onPressed: () {},
                  child: const Text('İçerik'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('ok → hiçbir şey gösterilmez', (tester) async {
      await pumpGate(tester, ClientUpdatePolicy.ok);
      expect(find.byKey(const ValueKey('client_update_recommended')), findsNothing);
      expect(find.byKey(const ValueKey('client_update_required')), findsNothing);
      expect(find.text('İçerik'), findsOneWidget);
    });

    testWidgets('recommended → kapatılabilir şerit, içerik kullanılabilir',
        (tester) async {
      await pumpGate(
        tester,
        const ClientUpdatePolicy(status: ClientUpdateStatus.recommended),
      );
      expect(find.text(AppStrings.updateRecommendedTitle), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('content_button')));
      await tester.tap(
        find.byKey(const ValueKey('client_update_recommended_dismiss')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('client_update_recommended')), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('client_update_recommended_dismissed_on'), isNotNull);
    });

    testWidgets('recommended şeridi 320px × 1.5x yazıda taşmaz', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clientUpdatePolicyProvider.overrideWith(
              (ref) async =>
                  const ClientUpdatePolicy(status: ClientUpdateStatus.recommended),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: ClientUpdateGate(child: child!),
            ),
            home: const Scaffold(body: SizedBox.expand()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('client_update_recommended')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('recommended bugün kapatıldıysa tekrar gösterilmez',
        (tester) async {
      final n = DateTime.now();
      SharedPreferences.setMockInitialValues({
        'client_update_recommended_dismissed_on': '${n.year}-${n.month}-${n.day}',
      });
      await pumpGate(
        tester,
        const ClientUpdatePolicy(status: ClientUpdateStatus.recommended),
      );
      expect(find.byKey(const ValueKey('client_update_recommended')), findsNothing);
    });

    testWidgets('required → tam ekran ama "Şimdilik devam et" ile geçilir',
        (tester) async {
      await pumpGate(
        tester,
        const ClientUpdatePolicy(
          status: ClientUpdateStatus.required,
          message: 'Sunucu mesajı',
        ),
      );
      expect(find.byKey(const ValueKey('client_update_required')), findsOneWidget);
      expect(find.text('Sunucu mesajı'), findsOneWidget);
      expect(find.text(AppStrings.updateActionLater), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('client_update_required_continue')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('client_update_required')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('content_button')));
    });

    testWidgets('politika hata verirse içerik normal açılır', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clientUpdatePolicyProvider.overrideWith(
              (ref) async => throw StateError('ağ yok'),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => ClientUpdateGate(child: child!),
            home: const Scaffold(body: Text('İçerik')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('İçerik'), findsOneWidget);
      expect(find.byKey(const ValueKey('client_update_required')), findsNothing);
    });
  });
}
