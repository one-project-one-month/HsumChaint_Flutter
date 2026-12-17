import 'package:hsum_chaint/features/authentication/widgets/auth_common.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hsum_chaint/core/navigation/app_routes.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/presentation/widgets/custom_text_field.dart';
import 'package:hsum_chaint/utils/extensions/num_extensions.dart';
import 'package:go_router/go_router.dart';
import '../../../presentation/widgets/primary_button.dart';

class ForgotPasswordPhoneScreen extends StatefulWidget {
  const ForgotPasswordPhoneScreen({super.key});

  @override
  State<ForgotPasswordPhoneScreen> createState() =>
      _ForgotPasswordPhoneScreenState();
}

class _ForgotPasswordPhoneScreenState extends State<ForgotPasswordPhoneScreen> {
  final TextEditingController emailController = TextEditingController();
  final AuthController auth = Get.find<AuthController>();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    final email = emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      Get.snackbar('လိုအပ်ချက်', 'မှန်ကန်သော အီးမေးလ်လိပ်စာ ရိုက်ထည့်ပေးပါ။');
      return;
    }

    final success = await auth.forgotPassword(email);
    if (success && mounted) {
      context.push(
        AppRoutes.optPath,
        extra: {'destination': email, 'purpose': 'RESET_PASSWORD'},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(
      () => PasswordPageWrapper(
        title: 'စကားဝှက် မေ့နေပါသလား',
        buttonText: 'အတည်ပြုကုဒ် ပို့ရန်',
        isLoading: auth.isLoading.value,
        onPressed: _submitEmail,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            28.h,
            const FieldLabel('အီးမေးလ်လိပ်စာ'),
            10.h,
            CustomInputTextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              textStyle: TextStyle(fontSize: 16, color: scheme.onSurface),
              labelText: 'အီးမေးလ်',
              hintText: 'အီးမေးလ်လိပ်စာ ရိုက်ထည့်ပါ',
              hintStyle: TextStyle(
                fontSize: 16,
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
              'အကောင့်ဖွင့်စဉ်က အသုံးပြုခဲ့သော အီးမေးလ်လိပ်စာကို ရိုက်ထည့်ပေးပါ။',
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PasswordPageWrapper extends StatelessWidget {
  const PasswordPageWrapper({
    super.key,
    required this.title,
    required this.child,
    required this.buttonText,
    required this.onPressed,
    this.isLoading = false,
  });

  final String title;
  final Widget child;
  final String buttonText;
  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: authTopGlowDecoration(theme.brightness),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    8.h,
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'နောက်သို့',
                          onPressed: () => context.pop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new,
                            color: scheme.onSurface,
                            size: 20,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: child,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: PrimaryButton(
                        text: buttonText,
                        isLoading: isLoading,
                        onPressed: onPressed,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}
