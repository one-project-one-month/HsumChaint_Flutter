import '../../../presentation/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../../core/navigation/app_routes.dart';
import '../controllers/auth_controller.dart';

class MobileAuthScreen extends StatefulWidget {
  final bool register, monk;
  const MobileAuthScreen({super.key, this.register = false, this.monk = false});
  @override
  State<MobileAuthScreen> createState() => _MobileAuthScreenState();
}

class _MobileAuthScreenState extends State<MobileAuthScreen> {
  final _form = GlobalKey<FormState>();
  final auth = Get.find<AuthController>();
  late bool _monk = widget.monk;
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AutofillGroup(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 28),
                    const Center(child: AppLogo(size: 88)),
                    const SizedBox(height: 16),
                    Text(
                      'Hsum Chaint (ဆွမ်းချိုင့်)',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'သဒ္ဓါတရားဖြင့် ဆွမ်းကပ်လှူကြပါစို့',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('ဝင်ရန်')),
                        ButtonSegment(value: true, label: Text('အကောင့်သစ်')),
                      ],
                      selected: {widget.register},
                      onSelectionChanged: (value) {
                        auth.clearControllers();
                        context.go(value.first ? '/user_signup' : '/login');
                      },
                    ),
                    const SizedBox(height: 24),
                    if (widget.register) ...[
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: false,
                            label: Text('အလှူရှင်'),
                            icon: Icon(Icons.volunteer_activism_outlined),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('သံဃာတော်'),
                            icon: Icon(Icons.temple_buddhist_outlined),
                          ),
                        ],
                        selected: {_monk},
                        onSelectionChanged: (v) =>
                            setState(() => _monk = v.first),
                      ),
                      const SizedBox(height: 20),
                      _field(
                        'အမည်',
                        auth.usernameController,
                        required: true,
                        autofillHints: const [AutofillHints.name],
                      ),
                      _field(
                        'အီးမေးလ်',
                        auth.emailController,
                        required: true,
                        keyboard: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'ကျေးဇူးပြု၍ အီးမေးလ် ဖြည့်စွက်ပေးပါ။';
                          }
                          if (!GetUtils.isEmail(v.trim())) {
                            return 'မှန်ကန်သော အီးမေးလ်လိပ်စာ ဖြစ်ရပါမည်။';
                          }
                          return null;
                        },
                      ),
                      _field(
                        'ဆက်သွယ်ရန် ဖုန်းနံပါတ် (ရှိပါက)',
                        auth.phoneController,
                        keyboard: TextInputType.phone,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                        ],
                        validator: (v) {
                          if (v != null &&
                              v.trim().isNotEmpty &&
                              !RegExp(r'^\+?[0-9]{7,15}$').hasMatch(v.trim())) {
                            return 'ဖုန်းနံပါတ်သည် အင်္ဂလိပ်ဂဏန်းများသာ ဖြစ်ရပါမည်။';
                          }
                          return null;
                        },
                      ),
                    ] else ...[
                      _field(
                        'အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ်',
                        auth.emailController,
                        required: true,
                        keyboard: TextInputType.text,
                        autofillHints: const [
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'ကျေးဇူးပြု၍ အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ် ဖြည့်စွက်ပေးပါ။';
                          }
                          final val = v.trim();
                          final isEmail = GetUtils.isEmail(val);
                          final isPhone = RegExp(
                            r'^\+?[0-9]{7,15}$',
                          ).hasMatch(val);
                          if (!isEmail && !isPhone) {
                            return 'မှန်ကန်သော အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ် ဖြစ်ရပါမည်။';
                          }
                          return null;
                        },
                      ),
                    ],

                    TextFormField(
                      controller: auth.passwordController,
                      obscureText: _obscure,
                      autofillHints: widget.register
                          ? const [AutofillHints.newPassword]
                          : const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: 'စကားဝှက်',
                        suffixIcon: IconButton(
                          tooltip: 'စကားဝှက် ပြမည် / ဝှက်မည်',
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'ကျေးဇူးပြု၍ ဖြည့်စွက်ပေးပါ။';
                        }
                        if (v.length < 6) {
                          return 'စကားဝှက်သည် အနည်းဆုံး ၆ လုံး ရှိရပါမည်။';
                        }
                        if (!RegExp(r'^[\x21-\x7E]+$').hasMatch(v)) {
                          return 'စကားဝှက်သည် အင်္ဂလိပ်စာလုံးနှင့် သင်္ကေတများသာ ဖြစ်ရပါမည်။';
                        }
                        return null;
                      },
                    ),
                    if (!widget.register) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () =>
                              context.push(AppRoutes.forgotPasswordPath),
                          child: const Text('စကားဝှက် မေ့နေပါသလား။'),
                        ),
                      ),
                    ] else
                      const SizedBox(height: 16),
                    if (widget.register) ...[
                      TextFormField(
                        controller: auth.confirmPasswordController,
                        obscureText: true,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: const InputDecoration(
                          labelText: 'စကားဝှက် အတည်ပြုရန်',
                        ),
                        validator: (v) => v != auth.passwordController.text
                            ? 'စကားဝှက်နှစ်ခု တူညီမှု မရှိပါ။'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      if (_monk) ...[
                        _field(
                          'ကျောင်းတိုက်အမည်',
                          auth.monasteryNameController,
                          required: true,
                        ),
                        _field(
                          'ကျောင်းတိုက်လိပ်စာ',
                          auth.monasteryAddressController,
                          required: true,
                        ),
                      ],
                    ],
                    Obx(() {
                      final busy =
                          auth.isLoading.value || auth.isOtpLoading.value;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            onPressed: busy ? null : _submit,
                            child: busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    widget.register
                                        ? 'အကောင့်ဖွင့်ရန်'
                                        : 'ဝင်ရောက်ရန်',
                                  ),
                          ),
                          if (busy)
                            Semantics(
                              liveRegion: true,
                              child: const Padding(
                                padding: EdgeInsets.only(top: 12),
                                child: Text(
                                  'ဝင်ရောက်နေသည်…',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      );
                    }),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    bool required = false,
    TextInputType keyboard = TextInputType.text,
    Iterable<String>? autofillHints,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(labelText: label),
      validator:
          validator ??
          ((v) => required && (v == null || v.trim().isEmpty)
              ? 'ကျေးဇူးပြု၍ ဖြည့်စွက်ပေးပါ။'
              : null),
    ),
  );

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!widget.register) {
      await auth.login();
      if (auth.currentUser.value != null) {
        TextInput.finishAutofillContext();
      }
      return;
    }
    auth.isLoading.value = true;
    try {
      final email = auth.emailController.text.trim();
      final otpSent = await auth.requestOtp(
        destination: email,
        channel: 'EMAIL',
        purpose: 'VERIFY_EMAIL',
      );
      if (otpSent && mounted) {
        context.push(
          AppRoutes.optPath,
          extra: {'destination': email, 'purpose': 'REGISTER', 'isMonk': _monk},
        );
      }
    } finally {
      auth.isLoading.value = false;
    }
  }
}
