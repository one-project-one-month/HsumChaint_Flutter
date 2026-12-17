import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'core/bindings/initial_bindings.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('my');
  final prefs = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(prefs, permanent: true);

  const secureStorage = FlutterSecureStorage();
  Get.put<FlutterSecureStorage>(secureStorage, permanent: true);

  final initialSession = await secureStorage.read(
    key: AuthController.sessionKey,
  );
  if (initialSession != null) {
    Get.put<String>(initialSession, tag: 'initial_session', permanent: true);
  }

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();

    if (!Get.isRegistered<AuthController>()) {
      InitialBindings().dependencies();
    }

    if (!Get.isRegistered<ThemeController>()) {
      Get.put(ThemeController(), permanent: true);
    }

    _appRouter = AppRouter(authController: Get.find<AuthController>());
  }

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _appRouter.router;

    return Obx(
      () => GetMaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Hsum Chaint',
        locale: const Locale('my'),
        supportedLocales: const [Locale('my'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: Get.find<ThemeController>().themeMode,
        routeInformationProvider: router.routeInformationProvider,
        routeInformationParser: router.routeInformationParser,
        routerDelegate: router.routerDelegate,
        backButtonDispatcher: router.backButtonDispatcher,
      ),
    );
  }
}
