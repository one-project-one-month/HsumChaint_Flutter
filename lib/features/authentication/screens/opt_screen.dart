import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:get/get.dart';
import 'package:hsum_chaint/core/navigation/app_routes.dart';
import 'package:hsum_chaint/features/authentication/controllers/auth_controller.dart';
import 'package:hsum_chaint/features/authentication/widgets/auth_common.dart';
import '../../../presentation/widgets/primary_button.dart';
import '../../../utils/extensions/extensions.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.destination,
    this.purpose = 'VERIFY_EMAIL',
    this.channel = 'EMAIL',
    this.isMonk = false,
  });

  final String destination;
  final String purpose;
  final String channel;
  final bool isMonk;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const _textColor = Color(0xFF1F1A17);
  static const _subtleTextColor = Color(0xFF3C342E);

  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final AuthController _authController = Get.find<AuthController>();

  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  int _secondsLeft = 60;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    Future.doWhile(() async {
      if (!mounted || _secondsLeft <= 0) return false;
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _secondsLeft--);
      return _secondsLeft > 0;
    });
  }

  String get _otp => _controllers.map((e) => e.text).join();

  void _onOtpChanged(String value, int index) {
    if (value.length > 1) {
      _controllers[index].text = value.substring(value.length - 1);
      _controllers[index].selection = const TextSelection.collapsed(offset: 1);
    }

    if (value.isNotEmpty && index < _focusNodes.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    setState(() {});
  }

  void _onBackspace(int index) {
    if (_controllers[index].text.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
      _controllers[index - 1].clear();
      setState(() {});
    }
  }

  void _verifyOtp() {
    if (_otp.length < 6) {
      Get.snackbar(
        'မမှန်ကန်ပါ',
        'ဂဏန်း ၆ လုံးပါ အတည်ပြုကုဒ်ကို အပြည့်အစုံ ရိုက်ထည့်ပေးပါ',
      );
      return;
    }

    if (widget.purpose == 'RESET_PASSWORD') {
      context.push(
        AppRoutes.resetPasswordPath,
        extra: {'email': widget.destination, 'otp': _otp},
      );
      return;
    }

    if (widget.purpose == 'REGISTER') {
      _authController
          .completeRegistration(otp: _otp, isMonk: widget.isMonk)
          .then((success) {
            if (success && mounted) {
              context.go('/calendar');
            }
          });
      return;
    }

    _authController
        .verifyOtp(
          destination: widget.destination,
          channel: widget.channel,
          purpose: widget.purpose,
          otp: _otp,
        )
        .then((success) {
          if (success && mounted) {
            context.go('/login');
          }
        });
  }

  void _resendOtp() {
    if (_secondsLeft > 0) return;

    for (final controller in _controllers) {
      controller.clear();
    }
    _focusNodes.first.requestFocus();

    setState(() {
      _secondsLeft = 60;
    });

    _startTimer();

    final purpose = widget.purpose == 'REGISTER'
        ? 'VERIFY_EMAIL'
        : widget.purpose;
    _authController.resendOtp(
      destination: widget.destination,
      channel: widget.channel,
      purpose: purpose,
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  Widget _otpBox(int index) {
    return Semantics(
      label: 'ကုဒ် ${index + 1} / 6',
      child: SizedBox(
        width: 40,
        height: 52,
        child: KeyboardListener(
          focusNode: FocusNode(skipTraversal: true),
          onKeyEvent: (event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.backspace) {
              _onBackspace(index);
            }
          },
          child: TextFormField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            autofillHints: index == 0
                ? const [AutofillHints.oneTimeCode]
                : null,
            textAlign: TextAlign.center,
            maxLength: 1,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: _textColor,
            ),
            decoration: InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: Colors.transparent,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AuthColors.fieldBorder,
                  width: 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AuthColors.fieldBorder,
                  width: 1.6,
                ),
              ),
            ),
            onChanged: (value) => _onOtpChanged(value, index),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          8.h,

          AuthPageHeader(
            title: 'အတည်ပြုကုဒ်',
            onBack: () => context.pop(),
          ).slideIn(delay: 80.ms, begin: const Offset(0, -0.08), fadeBegin: 0),

          22.h,

          const AuthLogo(
            size: 130,
          ).fadeScaleIn(duration: 250.ms, scaleBegin: 0.86),

          26.h,

          const Text(
            'အတည်ပြုကုဒ် စစ်ဆေးခြင်း',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _textColor,
            ),
          ).slideIn(
            delay: 80.ms,
            duration: 220.ms,
            begin: const Offset(0, 0.10),
            fadeBegin: 0,
          ),

          20.h,

          const Text(
            'ပေးပို့ထားသော အတည်ပြုကုဒ်ကို ရိုက်ထည့်ပါ',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textColor,
              height: 1.35,
            ),
          ).fadeIn(delay: 120.ms, duration: 220.ms),

          14.h,

          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 16,
                height: 1.45,
                color: _subtleTextColor,
              ),
              children: [
                const TextSpan(text: ''),
                TextSpan(
                  text: widget.destination,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: _textColor,
                  ),
                ),
                const TextSpan(
                  text:
                      ' သို့ ပေးပို့ထားသော ဂဏန်း ၆ လုံးပါ အတည်ပြုကုဒ်ကို ရိုက်ထည့်ပေးပါ။',
                ),
              ],
            ),
          ).fadeIn(delay: 150.ms, duration: 220.ms),

          18.h,

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, _otpBox),
          ).fadeIn(delay: 180.ms, duration: 220.ms),

          20.h,

          Obx(
            () => PrimaryButton(
              text: 'အတည်ပြုမည်',
              isLoading: _authController.isOtpLoading.value,
              onPressed: _verifyOtp,
            ).fadeIn(delay: 210.ms, duration: 220.ms),
          ),

          18.h,

          Column(
            children: [
              const Text(
                'အတည်ပြုကုဒ် မရရှိသေးပါသလား။',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: _subtleTextColor),
              ),
              6.h,
              TextButton(
                onPressed: _secondsLeft > 0 ? null : _resendOtp,
                child: Text(
                  _secondsLeft > 0
                      ? 'စက္ကန့် $_secondsLeft အတွင်း ပြန်ပို့မည်'
                      : 'ကုဒ် အသစ်ပြန်ပို့မည်',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ).fadeIn(delay: 240.ms, duration: 220.ms),

          40.h,
        ],
      ),
    );
  }
}
