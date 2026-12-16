import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/authentication/screens/forgotpwd_screen.dart';
import 'package:hsum_chaint/features/authentication/screens/resetpwd_screen.dart';
import 'package:hsum_chaint/features/mobile/common.dart';
import 'package:hsum_chaint/presentation/widgets/custom_text_field.dart';
import 'package:hsum_chaint/utils/extensions/num_extensions.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController currentPasswordController =
      TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final AuthController auth = Get.find<AuthController>();

  bool isCurrentPasswordVisible = false;
  bool isNewPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  int _secondsLeft = 0;

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    otpController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _secondsLeft = 60;
    Future.doWhile(() async {
      if (!mounted || _secondsLeft <= 0) return false;
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _secondsLeft--);
      return _secondsLeft > 0;
    });
  }

  Future<void> _requestOtp() async {
    if (_secondsLeft > 0) return;
    final success = await auth.requestChangePasswordOtp();
    if (success && mounted) {
      _startTimer();
    }
  }

  void _save() async {
    final currentPassword = currentPasswordController.text.trim();
    final newPassword = newPasswordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();
    final otp = otpController.text.trim();

    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      Get.snackbar('လိုအပ်ချက်', 'စကားဝှက်အကွက်များကို အပြည့်အစုံ ဖြည့်ပါ။');
      return;
    }

    if (otp.isEmpty || otp.length < 6) {
      Get.snackbar(
        'လိုအပ်ချက်',
        'သင့်အီးမေးလ်သို့ ပေးပို့ထားသော ဂဏန်း ၆ လုံးပါ ကုဒ်ကို ရိုက်ထည့်ပါ။',
      );
      return;
    }

    if (newPassword.length < 6) {
      Get.snackbar('မမှန်ကန်ပါ', 'စကားဝှက်သည် အနည်းဆုံး ၆ လုံး ရှိရပါမည်။');
      return;
    }

    if (!RegExp(r'^[\x21-\x7E]+$').hasMatch(currentPassword) ||
        !RegExp(r'^[\x21-\x7E]+$').hasMatch(newPassword)) {
      Get.snackbar(
        'မမှန်ကန်ပါ',
        'စကားဝှက်သည် အင်္ဂလိပ်စာလုံးနှင့် သင်္ကေတများသာ ဖြစ်ရပါမည်။',
      );
      return;
    }

    if (newPassword != confirmPassword) {
      Get.snackbar('မမှန်ကန်ပါ', 'စကားဝှက်နှစ်ခု တူညီမှု မရှိပါ။');
      return;
    }

    if (currentPassword == newPassword) {
      Get.snackbar(
        'မမှန်ကန်ပါ',
        'စကားဝှက်အသစ်သည် လက်ရှိစကားဝှက်နှင့် မတူညီရပါ။',
      );
      return;
    }

    final success = await auth.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      otp: otp,
    );

    if (success && mounted) {
      await showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => PasswordUpdatedBottomSheet(
          onGoToLogin: () {
            Navigator.pop(context);
            context.go('/login');
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(
      () => PasswordPageWrapper(
        title: 'စကားဝှက် ပြောင်းရန်',
        buttonText: 'သိမ်းဆည်းရန်',
        isLoading: auth.isLoading.value,
        onPressed: _save,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            24.h,
            const FieldLabel('လက်ရှိ စကားဝှက်'),
            10.h,
            PasswordField(
              controller: currentPasswordController,
              labelText: 'လက်ရှိ စကားဝှက်',
              hintText: 'လက်ရှိ စကားဝှက် ရိုက်ထည့်ပါ',
              isVisible: isCurrentPasswordVisible,
              onToggle: () {
                setState(() {
                  isCurrentPasswordVisible = !isCurrentPasswordVisible;
                });
              },
            ),
            18.h,
            const FieldLabel('စကားဝှက်အသစ်'),
            10.h,
            PasswordField(
              controller: newPasswordController,
              labelText: 'စကားဝှက်အသစ်',
              hintText: 'စကားဝှက်အသစ် ရိုက်ထည့်ပါ',
              isVisible: isNewPasswordVisible,
              onToggle: () {
                setState(() {
                  isNewPasswordVisible = !isNewPasswordVisible;
                });
              },
            ),
            18.h,
            const FieldLabel('စကားဝှက် အတည်ပြုရန်'),
            10.h,
            PasswordField(
              controller: confirmPasswordController,
              labelText: 'စကားဝှက် အတည်ပြုရန်',
              hintText: 'စကားဝှက်အသစ် ထပ်မံရိုက်ထည့်ပါ',
              isVisible: isConfirmPasswordVisible,
              onToggle: () {
                setState(() {
                  isConfirmPasswordVisible = !isConfirmPasswordVisible;
                });
              },
            ),
            18.h,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(child: FieldLabel('အီးမေးလ် အတည်ပြုကုဒ်')),
                TextButton(
                  onPressed: _secondsLeft > 0 || auth.isOtpLoading.value
                      ? null
                      : _requestOtp,
                  child: Text(
                    _secondsLeft > 0
                        ? 'ပြန်ပို့ရန် (${toBurmeseDigits('$_secondsLeft')} စက္ကန့်)'
                        : 'ကုဒ်ရယူရန်',
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            6.h,
            CustomInputTextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              textStyle: TextStyle(
                fontSize: 18,
                letterSpacing: 4,
                color: scheme.onSurface,
              ),
              labelText: 'အတည်ပြုကုဒ် (OTP)',
              hintText: 'ဂဏန်း ၆ လုံးပါ ကုဒ် ရိုက်ထည့်ပါ',
              hintStyle: TextStyle(
                fontSize: 16,
                letterSpacing: 0,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
              fillColor: scheme.surface,
              borderColor: scheme.outline,
              focusedBorderColor: scheme.primary,
              borderRadius: 12,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              showClearButton: false,
            ),
            12.h,
            Text(
              'လုံခြုံရေးအတွက် ဂဏန်း ၆ လုံးပါ ကုဒ်ကို သင့်အီးမေးလ်သို့ ပေးပို့ပေးပါမည်။',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            24.h,
          ],
        ),
      ),
    );
  }
}
