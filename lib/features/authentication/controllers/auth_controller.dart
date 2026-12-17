import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/api_service.dart';
import '../../../presentation/helpers/dialog_helper.dart';

class AuthController extends GetxController {
  AuthController(
    this._authRepository, {
    FlutterSecureStorage? secureStorage,
    String? initialSession,
  }) : _secureStorage =
           secureStorage ??
           (Get.isRegistered<FlutterSecureStorage>()
               ? Get.find<FlutterSecureStorage>()
               : const FlutterSecureStorage()),
       _initialSession =
           initialSession ??
           (Get.isRegistered<String>(tag: 'initial_session')
               ? Get.find<String>(tag: 'initial_session')
               : null);

  static const String sessionKey = 'user_session';

  final AuthRepository _authRepository;
  final ApiService _apiService = Get.find<ApiService>();
  final FlutterSecureStorage _secureStorage;
  final String? _initialSession;

  SharedPreferences? get _prefs => Get.isRegistered<SharedPreferences>()
      ? Get.find<SharedPreferences>()
      : null;

  final RxBool isLoading = false.obs;
  final RxBool isOtpLoading = false.obs;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  Future<void> _initFuture = Future.value();
  Future<void> _storageChain = Future.value();
  @visibleForTesting
  Future<void> flushStorage() async {
    await _initFuture;
    await _storageChain;
  }

  bool get isAuthenticated => currentUser.value != null;

  @override
  void onInit() {
    super.onInit();

    // 1. Restore persistent session: if pre-read in main(), use immediately.
    // Otherwise read asynchronously from FlutterSecureStorage with SharedPreferences migration fallback.
    if (_initialSession != null) {
      _applySessionString(_initialSession);
    } else {
      _initFuture = _restoreSession();
    }

    // 2. Automatically synchronize secure storage whenever currentUser changes.
    ever(currentUser, (user) {
      _storageChain = _storageChain.then((_) async {
        try {
          if (user != null) {
            await _secureStorage.write(
              key: sessionKey,
              value: jsonEncode(user.toJson()),
            );
          } else {
            await _secureStorage.delete(key: sessionKey);
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Session storage sync failed: ${e.runtimeType}');
          }
        }
      });
    });

    // 3. Keep storage synchronized when tokens are refreshed.
    _apiService.onTokenRefreshed = (newAccess, newRefresh) {
      final current = currentUser.value;
      if (current != null) {
        currentUser.value = UserModel.fromJson({
          ...current.toJson(),
          'accessToken': newAccess,
          'refreshToken': newRefresh,
        });
      }
    };

    // 4. Handle expired session.
    _apiService.onSessionExpired = () {
      _prefs?.remove(sessionKey);
      currentUser.value = null;
    };
  }

  bool _applySessionString(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final user = UserModel.fromJson(map);
      final userId = int.tryParse(user.id);
      final token = user.token;
      final refreshToken = user.refreshToken;
      if (token != null && refreshToken != null && userId != null) {
        _apiService.setSession(token, refreshToken, userId);
      }
      currentUser.value = user;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _restoreSession() async {
    try {
      final raw = await _secureStorage.read(key: sessionKey);
      if (raw != null) {
        if (!_applySessionString(raw)) {
          await _secureStorage.delete(key: sessionKey);
        }
        return;
      }
      // One-time fallback: read legacy unencrypted session from SharedPreferences, migrate, and clean up.
      final oldRaw = _prefs?.getString(sessionKey);
      if (oldRaw != null) {
        if (_applySessionString(oldRaw)) {
          await _secureStorage.write(key: sessionKey, value: oldRaw);
        }
        await _prefs?.remove(sessionKey);
      }
    } catch (_) {
      await _secureStorage.delete(key: sessionKey);
      await _prefs?.remove(sessionKey);
    }
  }

  // Inputs
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  final isPasswordVisible = false.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  final contactPhoneController = TextEditingController();
  final usernameController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final monasteryNameController = TextEditingController();
  final monasteryAddressController = TextEditingController();

  final isConfirmPasswordVisible = false.obs;

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    phoneController.dispose();
    usernameController.dispose();
    confirmPasswordController.dispose();
    monasteryNameController.dispose();
    monasteryAddressController.dispose();
    contactPhoneController.dispose();
    super.onClose();
  }

  void clearControllers() {
    emailController.clear();
    passwordController.clear();
    nameController.clear();
    phoneController.clear();
    usernameController.clear();
    confirmPasswordController.clear();
    monasteryNameController.clear();
    monasteryAddressController.clear();
    contactPhoneController.clear();
  }

  Future<void> login() async {
    if (Get.isSnackbarOpen) Get.back();
    final identifier = emailController.text.trim().isNotEmpty
        ? emailController.text.trim()
        : phoneController.text.trim();
    final password = passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      DialogHelper.showErrorSnackbar(
        title: 'အချက်အလက် မပြည့်စုံပါ',
        message: 'အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ်နှင့် စကားဝှက် ဖြည့်စွက်ပေးပါ။',
      );
      return;
    }

    // Hide keyboard
    FocusManager.instance.primaryFocus?.unfocus();
    isLoading.value = true;

    final (failure, user) = await _authRepository.login(identifier, password);

    isLoading.value = false;

    if (failure != null) {
      DialogHelper.showErrorSnackbar(
        title: 'ဝင်ရောက်၍ မရပါ',
        message: failure.message,
      );
    } else if (user != null) {
      currentUser.value = user;
      DialogHelper.showSuccessSnackbar(
        title: 'အောင်မြင်ပါသည်',
        message: 'ပြန်လည်ကြိုဆိုပါတယ်၊ ${user.name}',
      );
      clearControllers();
      // GoRouter redirects authenticated users away from auth routes.
    }
  }

  Future<bool> signupUser({String? otp}) async {
    // Hide keyboard
    FocusManager.instance.primaryFocus?.unfocus();
    isLoading.value = true;

    final email = emailController.text.trim();
    final username = usernameController.text.trim();
    final password = passwordController.text;
    final phone = phoneController.text.trim();
    final contactPhone = contactPhoneController.text.trim();

    final (failure, user) = await _authRepository.signupUser(
      phone: phone.isEmpty ? null : phone,
      username: username,
      password: password,
      email: email,
      contactPhone: contactPhone.isEmpty ? null : contactPhone,
      otp: otp,
    );

    isLoading.value = false;

    if (failure != null || user == null) {
      DialogHelper.showErrorSnackbar(
        title: 'အကောင့်ဖွင့်၍ မရပါ',
        message: failure?.message ?? 'အကောင့်အသစ် ဖန်တီး၍ မရသေးပါ။',
      );
      return false;
    }

    currentUser.value = user;
    clearControllers();
    DialogHelper.showSuccessSnackbar(
      title: 'အကောင့်ဖွင့်ပြီးပါပြီ',
      message: 'ကြိုဆိုပါသည် ${user.name}!',
    );
    return true;
  }

  Future<bool> signupMonk({String? otp}) async {
    // Hide keyboard
    FocusManager.instance.primaryFocus?.unfocus();
    isLoading.value = true;

    final email = emailController.text.trim();
    final username = usernameController.text.trim();
    final password = passwordController.text;
    final monasteryName = monasteryNameController.text.trim();
    final monasteryAddress = monasteryAddressController.text.trim();
    final phone = phoneController.text.trim();

    final (failure, user) = await _authRepository.signupMonk(
      phone: phone.isEmpty ? null : phone,
      username: username,
      password: password,
      monasteryName: monasteryName,
      monasteryAddress: monasteryAddress,
      email: email,
      otp: otp,
    );

    isLoading.value = false;

    if (failure != null || user == null) {
      DialogHelper.showErrorSnackbar(
        title: 'အကောင့်ဖွင့်၍ မရပါ',
        message: failure?.message ?? 'အကောင့်အသစ် ဖန်တီး၍ မရသေးပါ။',
      );
      return false;
    }

    currentUser.value = user;
    clearControllers();
    DialogHelper.showSuccessSnackbar(
      title: 'အကောင့်ဖွင့်ပြီးပါပြီ',
      message: 'ကြိုဆိုပါသည် ${user.name}!',
    );
    return true;
  }

  Future<bool> completeRegistration({
    required String otp,
    required bool isMonk,
  }) async {
    return isMonk ? await signupMonk(otp: otp) : await signupUser(otp: otp);
  }

  void logout() {
    DialogHelper.showPromptDialog(
      title: 'အကောင့်မှ ထွက်မည်',
      description: 'အကောင့်မှ ထွက်ရန် သေချာပါသလား။',
      confirmText: 'ထွက်မည်',
      cancelText: 'မထွက်ပါ',
      destructive: true,
      onConfirm: () async {
        final refreshToken = currentUser.value?.refreshToken;
        final (failure, ok) = await _authRepository.logout(
          refreshToken: refreshToken,
        );
        if (failure != null || !ok) {
          DialogHelper.showErrorSnackbar(
            title: 'ထွက်၍ မရပါ',
            message:
                failure?.message ??
                'အင်တာနက်လိုင်း ချိတ်ဆက်၍ မရပါ။ လိုင်းကောင်းမှ ပြန်လည်ကြိုးစားပါ။',
          );
          return;
        }

        await _prefs?.remove(sessionKey);
        _apiService.clearSession();
        currentUser.value = null;
        clearControllers();
        DialogHelper.showSuccessSnackbar(
          title: 'ထွက်ပြီးပါပြီ',
          message: 'အကောင့်မှ အောင်မြင်စွာ ထွက်ပြီးပါပြီ။',
        );
        // GoRouter redirects guests back to the login route.
      },
    );
  }

  Future<bool> requestRegisterOtp(String destination) async {
    isOtpLoading.value = true;
    final (failure, ok) = await _authRepository.requestRegisterOtp(destination);
    isOtpLoading.value = false;

    if (failure != null || !ok) {
      final msg = failure?.message ?? '';
      if (msg.toLowerCase().contains('wait before requesting another otp')) {
        DialogHelper.showSuccessSnackbar(
          title: 'ကုဒ် ပို့ထားပြီး ဖြစ်ပါသည်',
          message:
              '$destination သို့ အတည်ပြုကုဒ် ပို့ထားပြီး ဖြစ်ပါသည်။ အီးမေးလ်ထဲမှ ကုဒ်ကို ရိုက်ထည့်ပေးပါ။',
        );
        return true;
      }

      DialogHelper.showErrorSnackbar(
        title: 'ကုဒ် ပို့မရပါ',
        message: failure?.message ?? 'အတည်ပြုကုဒ် ပေးပို့၍ မရသေးပါ။',
      );
      return false;
    }

    DialogHelper.showSuccessSnackbar(
      title: 'ကုဒ် ပို့ပြီးပါပြီ',
      message: '$destination သို့ အတည်ပြုကုဒ် ပေးပို့ထားပြီး ဖြစ်ပါသည်။',
    );
    return true;
  }

  Future<void> resendOtp({
    required String destination,
    required String purpose,
  }) async {
    isOtpLoading.value = true;
    final (failure, success) = purpose == 'RESET_PASSWORD'
        ? await _authRepository.forgotPassword(destination)
        : await _authRepository.requestRegisterOtp(destination);
    isOtpLoading.value = false;

    if (failure != null || !success) {
      final msg = failure?.message ?? '';
      final displayMessage =
          msg.toLowerCase().contains('wait before requesting another otp')
          ? 'ကျေးဇူးပြု၍ ခဏစောင့်ပြီးမှ နောက်တစ်ကြိမ် ကုဒ်ပြန်တောင်းပေးပါ။'
          : (failure?.message ?? 'လောလောဆယ် ကုဒ်ပြန်ပို့၍ မရသေးပါ။');
      DialogHelper.showErrorSnackbar(
        title: 'ပြန်ပို့ မအောင်မြင်ပါ',
        message: displayMessage,
      );
    } else {
      DialogHelper.showSuccessSnackbar(
        title: 'ကုဒ် ပို့ပြီးပါပြီ',
        message: 'အတည်ပြုကုဒ် အသစ်တစ်စောင် ပေးပို့ထားပြီး ဖြစ်ပါသည်။',
      );
    }
  }

  Future<bool> forgotPassword(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      DialogHelper.showErrorSnackbar(
        title: 'အီးမေးလ် မမှန်ကန်ပါ',
        message: 'မှန်ကန်သော အီးမေးလ်လိပ်စာ ရိုက်ထည့်ပေးပါ။',
      );
      return false;
    }

    isLoading.value = true;
    final (failure, ok) = await _authRepository.forgotPassword(cleanEmail);
    isLoading.value = false;

    if (failure != null || !ok) {
      DialogHelper.showErrorSnackbar(
        title: 'ကုဒ် ပို့မရပါ',
        message:
            failure?.message ??
            'စကားဝှက် ပြန်လည်သတ်မှတ်ရန် ကုဒ်ပေးပို့၍ မရသေးပါ။',
      );
      return false;
    }

    DialogHelper.showSuccessSnackbar(
      title: 'ကုဒ် ပို့ပြီးပါပြီ',
      message: '$cleanEmail သို့ အတည်ပြုကုဒ် ပေးပို့ထားပြီး ဖြစ်ပါသည်။',
    );
    return true;
  }

  Future<bool> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      DialogHelper.showErrorSnackbar(
        title: 'စကားဝှက် မမှန်ကန်ပါ',
        message: 'စကားဝှက်သည် အနည်းဆုံး ၆ လုံး ရှိရပါမည်။',
      );
      return false;
    }

    isLoading.value = true;
    final (failure, ok) = await _authRepository.resetPassword(
      email: email.trim().toLowerCase(),
      otp: otp.trim(),
      newPassword: newPassword,
    );
    isLoading.value = false;

    if (failure != null || !ok) {
      DialogHelper.showErrorSnackbar(
        title: 'ပြင်ဆင်၍ မရပါ',
        message: failure?.message ?? 'စကားဝှက် ပြန်လည်သတ်မှတ်၍ မရသေးပါ။',
      );
      return false;
    }

    DialogHelper.showSuccessSnackbar(
      title: 'အောင်မြင်ပါသည်',
      message: 'စကားဝှက် ပြန်လည်သတ်မှတ်ပြီးပါပြီ။ ပြန်လည်ဝင်ရောက်ပေးပါ။',
    );
    clearControllers();
    return true;
  }

  Future<bool> requestChangePasswordOtp() async {
    isOtpLoading.value = true;
    final (failure, ok) = await _authRepository.requestChangePasswordOtp();
    isOtpLoading.value = false;

    if (failure != null || !ok) {
      DialogHelper.showErrorSnackbar(
        title: 'ကုဒ် ပို့မရပါ',
        message: failure?.message ?? 'အတည်ပြုကုဒ် ပေးပို့၍ မရသေးပါ။',
      );
      return false;
    }

    DialogHelper.showSuccessSnackbar(
      title: 'ကုဒ် ပို့ပြီးပါပြီ',
      message: 'သင့်အီးမေးလ်သို့ အတည်ပြုကုဒ် ပေးပို့ထားပြီး ဖြစ်ပါသည်။',
    );
    return true;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String otp,
  }) async {
    if (newPassword.length < 6) {
      DialogHelper.showErrorSnackbar(
        title: 'စကားဝှက် မမှန်ကန်ပါ',
        message: 'စကားဝှက်အသစ်သည် အနည်းဆုံး ၆ လုံး ရှိရပါမည်။',
      );
      return false;
    }

    isLoading.value = true;
    final (failure, ok) = await _authRepository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      otp: otp.trim(),
    );
    isLoading.value = false;

    if (failure != null || !ok) {
      DialogHelper.showErrorSnackbar(
        title: 'စကားဝှက် ပြောင်း၍ မရပါ',
        message: failure?.message ?? 'စကားဝှက် ပြောင်းလဲ၍ မရသေးပါ။',
      );
      return false;
    }

    DialogHelper.showSuccessSnackbar(
      title: 'အောင်မြင်ပါသည်',
      message: 'စကားဝှက် ပြောင်းလဲပြီးပါပြီ။ ပြန်လည်ဝင်ရောက်ပေးပါ။',
    );
    await _prefs?.remove(sessionKey);
    _apiService.clearSession();
    currentUser.value = null;
    clearControllers();
    return true;
  }
}
