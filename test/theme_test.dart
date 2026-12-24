import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hsum_chaint/core/theme/app_theme.dart';
import 'package:hsum_chaint/core/theme/theme_controller.dart';
import 'package:hsum_chaint/features/authentication/widgets/auth_common.dart';
import 'package:hsum_chaint/features/home/screens/home_screen.dart';
import 'package:hsum_chaint/features/mobile/common.dart';
import 'package:hsum_chaint/features/mobile/profile_screen.dart';
import 'package:hsum_chaint/presentation/helpers/dialog_helper.dart';
import 'package:hsum_chaint/presentation/widgets/primary_button.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

void main() {
  tearDown(Get.reset);
  test(
    'theme preference restores all modes and falls back for invalid values',
    () async {
      for (final value in ['system', 'light', 'dark', 'invalid']) {
        Get.reset();
        SharedPreferences.setMockInitialValues({'theme_mode': value});
        Get.put(await SharedPreferences.getInstance());
        final controller = Get.put(ThemeController());
        expect(controller.themeMode, switch (value) {
          'system' => ThemeMode.system,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.light,
        });
        await controller.setThemeMode(ThemeMode.dark);
        expect(Get.find<SharedPreferences>().getString('theme_mode'), 'dark');
      }
    },
  );

  test('light and dark text and primary actions meet AA contrast', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      final scheme = theme.colorScheme;
      for (final bg in [scheme.surface, theme.scaffoldBackgroundColor]) {
        expect(contrast(scheme.onSurface, bg), greaterThanOrEqualTo(4.5));
        expect(
          contrast(scheme.onSurfaceVariant, bg),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(
        contrast(scheme.primary, scheme.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(scheme.primaryContainer, scheme.onPrimaryContainer),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('input borders, auth hint and primary text meet contrast', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      // Arrange
      final scheme = theme.colorScheme;
      final enabledBorder =
          theme.inputDecorationTheme.enabledBorder as OutlineInputBorder;
      final borderColor = enabledBorder.borderSide.color;
      final fillColor = theme.inputDecorationTheme.fillColor!;

      // Assert: actual field border meets 3:1 against both card and field fill
      expect(contrast(borderColor, scheme.surface), greaterThanOrEqualTo(3));
      expect(contrast(borderColor, fillColor), greaterThanOrEqualTo(3));
      expect(
        contrast(scheme.secondaryContainer, scheme.onSecondaryContainer),
        greaterThanOrEqualTo(4.5),
      );
      expect(scheme.secondaryContainer, scheme.primaryContainer);
      expect(scheme.onSecondaryContainer, scheme.onPrimaryContainer);
      expect(
        contrast(scheme.primary, theme.scaffoldBackgroundColor),
        greaterThanOrEqualTo(4.5),
      );
    }
    expect(
      contrast(AuthColors.hint, AuthColors.background),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AuthColors.brand, AuthColors.background),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AuthColors.fieldBorder, AuthColors.background),
      greaterThanOrEqualTo(3),
    );
  });

  testWidgets('profile theme selection persists and changes app appearance', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Get.put(await SharedPreferences.getInstance());
    final controller = Get.put(ThemeController());
    await tester.pumpWidget(
      Obx(
        () => MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: controller.themeMode,
          home: const Scaffold(
            body: SingleChildScrollView(child: ThemeModeCard()),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ညမှောင်'));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(ThemeModeCard))).brightness,
      Brightness.dark,
    );
    expect(Get.find<SharedPreferences>().getString('theme_mode'), 'dark');
    await tester.tap(find.text('စနစ်အတိုင်း'));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.system);
    expect(Get.find<SharedPreferences>().getString('theme_mode'), 'system');
  });

  testWidgets('reduced motion keeps button still and preserves activation', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: PrimaryButton(text: 'လှူဒါန်းရန်', onPressed: () => taps++),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ElevatedButton)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(
      tester.getSize(find.byType(ElevatedButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('appearance settings support narrow screens and enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.put(ThemeController());
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: const Scaffold(
              body: SingleChildScrollView(child: ThemeModeCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'status pills have accessible labels and contrast in both themes',
    (tester) async {
      final semantics = tester.ensureSemantics();

      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(theme.brightness),
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  for (var status = 0; status < 8; status++)
                    StatusBadge(status: status, label: 'Status $status'),
                ],
              ),
            ),
          ),
        );
        for (var status = 0; status < 8; status++) {
          expect(find.bySemanticsLabel('Status $status'), findsOneWidget);
          final text = tester.widget<Text>(find.text('Status $status'));
          final container = tester.widget<Container>(
            find.descendant(
              of: find.byWidgetPredicate(
                (w) => w is StatusBadge && w.status == status,
              ),
              matching: find.byType(Container),
            ),
          );
          expect(
            contrast(
              text.style!.color!,
              (container.decoration! as BoxDecoration).color!,
            ),
            greaterThanOrEqualTo(4.5),
          );
        }
        expect(tester.takeException(), isNull);
      }
      semantics.dispose();
    },
  );

  testWidgets(
    'all six donation statuses have distinct badge background colours in light and dark',
    (tester) async {
      // Arrange & Act
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final backgrounds = <Color>{};
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(theme.brightness),
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  for (var id = 0; id < 6; id++)
                    StatusBadge(status: id, label: 'Status $id'),
                ],
              ),
            ),
          ),
        );

        // Assert
        final containers = tester.widgetList<Container>(
          find.descendant(
            of: find.byType(StatusBadge),
            matching: find.byType(Container),
          ),
        );
        for (final container in containers) {
          final decoration = container.decoration as BoxDecoration?;
          if (decoration?.color != null) {
            backgrounds.add(decoration!.color!);
          }
        }
        expect(backgrounds.length, 6);
      }
    },
  );

  testWidgets(
    'theme error roles, dialog surface, status contrast, and logout dialog contrast meet AA',
    (tester) async {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final scheme = theme.colorScheme;
        expect(
          contrast(scheme.error, scheme.onError),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.errorContainer, scheme.onErrorContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(theme.dialogTheme.backgroundColor, scheme.surface);

        // Logout dialog buttons: cancel (onSurfaceVariant on surface), confirm (onError on error)
        expect(
          contrast(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onError, scheme.error),
          greaterThanOrEqualTo(4.5),
        );

        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(theme.brightness),
            theme: theme,
            home: Builder(
              builder: (context) {
                final pending = donationStatusColors(context, 0);
                expect(scheme.primaryContainer, isNot(pending.fill));

                for (var s = 0; s < 6; s++) {
                  final c = donationStatusColors(context, s);
                  expect(
                    contrast(c.text, c.fill),
                    greaterThanOrEqualTo(4.5),
                    reason: 'status $s badge text contrast',
                  );
                }
                for (var s = 0; s < 4; s++) {
                  final c = donationStatusColors(context, s);
                  expect(
                    contrast(c.dot, scheme.surface),
                    greaterThanOrEqualTo(3.0),
                    reason: 'status $s dot on card',
                  );
                  expect(
                    contrast(c.dot, c.cell),
                    greaterThanOrEqualTo(3.0),
                    reason: 'status $s dot on cell tint',
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        );
      }
    },
  );

  testWidgets('prompt dialog closes on cancel and on confirm', (tester) async {
    // Arrange: same router setup as the app, where Get.isDialogOpen stays false
    final router = GoRouter(
      navigatorKey: Get.key,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      GetMaterialApp.router(
        theme: AppTheme.lightTheme,
        routeInformationProvider: router.routeInformationProvider,
        routeInformationParser: router.routeInformationParser,
        routerDelegate: router.routerDelegate,
      ),
    );
    await tester.pumpAndSettle();
    var confirmed = 0;

    for (final (button, expected) in [('No', 0), ('Yes', 1)]) {
      DialogHelper.showPromptDialog(
        title: 'Title',
        description: 'Description',
        confirmText: 'Yes',
        cancelText: 'No',
        destructive: true,
        onConfirm: () => confirmed++,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      // Act
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('home'), findsOneWidget);
      expect(confirmed, expected);
    }
  });

  testWidgets('notched nav + button uses solid primary colour in both themes', (
    tester,
  ) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      // Arrange
      final scheme = theme.colorScheme;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(theme.brightness),
          theme: theme,
          home: Scaffold(
            bottomNavigationBar: NotchedBottomNavBar(
              selectedIndex: 0,
              labels: const [
                'ပြက္ခဒိန်',
                'အလှူများ',
                'ကျောင်းတိုက်',
                'ပရိုဖိုင်',
              ],
              icons: const [
                Icons.calendar_month_outlined,
                Icons.volunteer_activism_outlined,
                Icons.temple_buddhist_outlined,
                Icons.person_outline,
              ],
              activeIcons: const [
                Icons.calendar_month,
                Icons.volunteer_activism,
                Icons.temple_buddhist,
                Icons.person,
              ],
              reduceMotion: true,
              canCreate: true,
              createLabel: 'အလှူအသစ်',
              onTabSelected: (_) {},
              onCreatePressed: () {},
            ),
          ),
        ),
      );

      // Act
      final addIcon = tester.widget<Icon>(find.byIcon(Icons.add_rounded));
      final decoratedBox = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byIcon(Icons.add_rounded),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = decoratedBox.decoration as BoxDecoration;

      // Assert
      expect(decoration.gradient, isNull);
      expect(decoration.color, scheme.primary);
      expect(addIcon.color, scheme.onPrimary);
      expect(
        contrast(scheme.primary, scheme.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}
