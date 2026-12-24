import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mobile_repository.dart';
import '../../data/services/api_service.dart';
import '../../data/services/push_client.dart';
import '../../features/authentication/controllers/auth_controller.dart';
import '../../features/mobile/push_service.dart';
import '../theme/theme_controller.dart';

class InitialBindings extends Bindings {
  @override
  void dependencies() {
    // 1. Core Services (Kept alive during app lifecycle)
    Get.put(ApiService(), permanent: true);

    // 2. Data layer dependencies
    Get.lazyPut(AuthProvider.new, fenix: true);
    Get.lazyPut(() => AuthRepository(Get.find<AuthProvider>()), fenix: true);

    // 3. Core Controllers
    Get.put(ThemeController(), permanent: true);
    final auth = Get.put(
      AuthController(Get.find<AuthRepository>()),
      permanent: true,
    );

    // 4. Phone pop-ups
    if (PushService.isSupported && Get.isRegistered<SharedPreferences>()) {
      Get.put(
        PushService(
          currentUser: auth.currentUser,
          saveToken: MobileRepository(Get.find<ApiService>()).savePushToken,
          client: PushClient(),
          prefs: Get.find<SharedPreferences>(),
        ),
        permanent: true,
      );
    }
  }
}
