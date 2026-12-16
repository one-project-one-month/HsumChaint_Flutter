import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/authentication/screens/forgotpwd_screen.dart';
import 'package:hsum_chaint/presentation/widgets/custom_text_field.dart';
import 'package:hsum_chaint/presentation/widgets/primary_button.dart';
import 'package:hsum_chaint/utils/extensions/num_extensions.dart';

class ForgotPasswordResetScreen extends StatefulWidget {
  final String? email;
  final String? otp;
  const ForgotPasswordResetScreen({super.key, this.email, this.otp});

  @override
  State<ForgotPasswordResetScreen> createState() =>
      _ForgotPasswordResetScreenState();
}

class _ForgotPasswordResetScreenState extends State<ForgotPasswordResetScreen> {
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final AuthController auth = Get.find<AuthController>();

  bool isNewPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  @override
  void dispose() {
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _save() async {
    final email = widget.email ?? '';
    final otp = widget.otp ?? '';
    final newPassword = newPasswordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (email.isEmpty || otp.isEmpty) {
      Get.snackbar(
        'အမှားအယွင်း',
        'အီးမေးလ် သို့မဟုတ် အတည်ပြုကုဒ် မပြည့်စုံပါ။ ကုဒ်ပြန်တောင်းပေးပါ။',
      );
      return;
    }

    if (newPassword.isEmpty || confirmPassword.isEmpty) {
      Get.snackbar('လိုအပ်ချက်', 'စကားဝှက်အကွက်များကို အပြည့်အစုံ ဖြည့်ပါ။');
      return;
    }

    if (newPassword.length < 6) {
      Get.snackbar('မမှန်ကန်ပါ', 'စကားဝှက်သည် အနည်းဆုံး ၆ လုံး ရှိရပါမည်။');
      return;
    }

    if (!RegExp(r'^[\x21-\x7E]+$').hasMatch(newPassword)) {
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

    final success = await auth.resetPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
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
    return Obx(
      () => PasswordPageWrapper(
        title: 'စကားဝှက် အသစ်သတ်မှတ်ရန်',
        buttonText: 'သိမ်းဆည်းရန်',
        isLoading: auth.isLoading.value,
        onPressed: _save,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            28.h,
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
              hintText: 'စကားဝှက်ကို ထပ်မံရိုက်ထည့်ပါ',
              isVisible: isConfirmPasswordVisible,
              onToggle: () {
                setState(() {
                  isConfirmPasswordVisible = !isConfirmPasswordVisible;
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

class PasswordField extends StatelessWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.labelText,
    required this.hintText,
    required this.isVisible,
    required this.onToggle,
  });

  final TextEditingController controller;
  final String? labelText;
  final String hintText;
  final bool isVisible;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomInputTextField(
      controller: controller,
      textStyle: TextStyle(fontSize: 16, color: scheme.onSurface),
      labelText: labelText,
      hintText: hintText,
      hintStyle: TextStyle(
        fontSize: 16,
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w400,
      ),
      fillColor: scheme.surface,
      borderColor: scheme.outline,
      focusedBorderColor: scheme.primary,
      borderRadius: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      obscureText: !isVisible,
      showClearButton: false,
      suffixIcon: IconButton(
        tooltip: 'စကားဝှက် ပြမည် / ဝှက်မည်',
        onPressed: onToggle,
        icon: Icon(
          isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class PasswordUpdatedBottomSheet extends StatelessWidget {
  const PasswordUpdatedBottomSheet({super.key, required this.onGoToLogin});

  final VoidCallback onGoToLogin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              26.h,
              Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: Color(0xFF15803D),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 34),
              ),
              26.h,
              Text(
                'စကားဝှက် ပြောင်းလဲပြီးပါပြီ။',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              24.h,
              PrimaryButton(
                text: 'ဝင်ရောက်ရန် စာမျက်နှာသို့',
                isLoading: false,
                onPressed: onGoToLogin,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
