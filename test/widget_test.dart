import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:towerisp/app/app.dart';
import 'package:towerisp/app/app_controller.dart';
import 'package:towerisp/core/network/token_storage.dart';
import 'package:towerisp/ui/core/responsive/responsive.dart';
import 'package:towerisp/ui/core/theme/app_theme.dart';
import 'package:towerisp/ui/core/widgets/app_widgets.dart';

class _InMemoryTokenStorage extends TokenStorage {
  String? _access;
  String? _refresh;
  String? _fullName;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    String? fullName,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
    if (fullName != null) _fullName = fullName;
  }

  @override
  Future<String?> getAccessToken() async => _access;

  @override
  Future<String?> getRefreshToken() async => _refresh;

  @override
  Future<String?> getFullName() async => _fullName;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
    _fullName = null;
  }
}

void main() {
  testWidgets('TowerIspApp renders compact mobile login screen cleanly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = AppController(
      tokenStorageOverride: _InMemoryTokenStorage(),
    );

    await tester.pumpWidget(TowerIspApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('مرحباً بك في TowerISP'), findsOneWidget);
    expect(find.text('towerapi.runasp.net'), findsNothing);
    // Split-pane feature tiles should NOT appear on compact mobile
    expect(find.text('الجباية والعهد المالية'), findsNothing);

    await tester.tap(find.text('دخول إلى النظام'));
    await tester.pump();

    expect(find.text('يرجى إدخال اسم المستخدم'), findsOneWidget);
    expect(find.text('يرجى إدخال كلمة المرور'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.light_mode_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.themeMode, ThemeMode.light);

    controller.dispose();
  });

  testWidgets('TowerIspApp renders split 2-pane login layout on desktop', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = AppController(
      tokenStorageOverride: _InMemoryTokenStorage(),
    );

    await tester.pumpWidget(TowerIspApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('مرحباً بك في TowerISP'), findsOneWidget);
    expect(find.text('الجباية والعهد المالية'), findsOneWidget);
    expect(find.text('دخول إلى النظام'), findsOneWidget);
    expect(tester.takeException(), isNull);

    controller.dispose();
  });

  testWidgets(
    'showAppBottomSheet uses bottom sheet on compact and centered dialog on wide screens',
    (WidgetTester tester) async {
      // 1) Compact mobile -> BottomSheet
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var mobileDisposed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  final formKey = GlobalKey<FormState>();
                  final ctrl = TextEditingController();
                  showAppBottomSheet<bool>(
                    context: context,
                    title: 'اختبار الحفظ',
                    onDispose: () {
                      ctrl.dispose();
                      mobileDisposed = true;
                    },
                    builder: (sheetCtx) => Form(
                      key: formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: ctrl,
                            validator: (v) =>
                                v == null || v.isEmpty ? 'مطلوب' : null,
                          ),
                          FilledButton(
                            onPressed: () {
                              if (formKey.currentState?.validate() ?? false) {
                                Navigator.of(sheetCtx).pop(true);
                              }
                            },
                            child: const Text('حفظ'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: const Text('فتح'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('فتح'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);

      await tester.enterText(find.byType(TextFormField), 'برج الشمال');
      await tester.tap(find.text('حفظ'));
      await tester.pump();
      expect(mobileDisposed, isFalse);

      await tester.pumpAndSettle();
      expect(mobileDisposed, isTrue);
      expect(tester.takeException(), isNull);

      // 2) Tablet / Desktop -> Centered Dialog
      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpAndSettle();

      mobileDisposed = false;
      await tester.tap(find.text('فتح'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'برج الجنوب');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(mobileDisposed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ResponsiveCardList adapts columns across mobile, tablet, desktop', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.reset);

    Widget buildGrid() => MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: ResponsiveCardList(
              itemCount: 6,
              minCardWidth: 340,
              maxColumns: 3,
              itemBuilder: (_, i) => SizedBox(
                height: 60,
                child: Text('Item $i'),
              ),
            ),
          ),
        );

    // Compact (390px) -> 1 column (no Row wrapping items)
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(buildGrid());
    expect(find.byType(Row), findsNothing);

    // Medium (800px) -> 2 columns (3 rows of 2)
    tester.view.physicalSize = const Size(800, 800);
    await tester.pumpWidget(buildGrid());
    expect(find.byType(Row), findsNWidgets(3));

    // Expanded (1280px) -> 3 columns (2 rows of 3)
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpWidget(buildGrid());
    expect(find.byType(Row), findsNWidgets(2));
  });
}
