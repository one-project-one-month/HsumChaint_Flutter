import 'dart:ui';
import '../../../presentation/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme_controller.dart';
import '../../mobile/common.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_common.dart';

class MobileAuthScreen extends StatefulWidget {
  final bool register, monk;
  const MobileAuthScreen({super.key, this.register = false, this.monk = false});
  @override
  State<MobileAuthScreen> createState() => _MobileAuthScreenState();
}

class _MobileAuthScreenState extends State<MobileAuthScreen>
    with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final auth = Get.find<AuthController>();
  late bool _monk = widget.monk;
  bool _obscure = true;
  bool _obscureConfirm = true;
  late final AnimationController _riseController;
  late final Animation<double> _riseCurve;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _scaleAnimation;
  bool _didStartEntrance = false;

  @override
  void initState() {
    super.initState();
    _riseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _riseCurve = CurvedAnimation(
      parent: _riseController,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(_riseCurve);
    _scaleAnimation = Tween<double>(begin: 0.98, end: 1.0).animate(_riseCurve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartEntrance) {
      _didStartEntrance = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _riseController.value = 1.0;
      } else {
        _riseController.forward();
      }
    }
  }

  @override
  void didUpdateWidget(covariant MobileAuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.monk != widget.monk) {
      _monk = widget.monk;
    }
  }

  @override
  void dispose() {
    _riseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final useFrost = !reduceMotion && !highContrast;
    final themeController = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController(), permanent: true);

    final glassColor = dark
        ? scheme.surface.withValues(alpha: useFrost ? 0.78 : 0.96)
        : Colors.white.withValues(alpha: useFrost ? 0.72 : 0.96);
    final glassBorder = dark
        ? scheme.primary.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.72);

    final compact = MediaQuery.sizeOf(context).width < 380;
    final cardPadding = compact ? 16.0 : 20.0;
    final formCardContent = Container(
      padding: EdgeInsets.all(cardPadding),
      decoration: BoxDecoration(
        color: glassColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: glassBorder),
        boxShadow: [
          BoxShadow(
            color: (dark ? Colors.black : const Color(0xFFA14F06)).withValues(
              alpha: dark ? 0.28 : 0.10,
            ),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AuthModeSwitcher(
                register: widget.register,
                onChanged: (isRegister) {
                  if (isRegister == widget.register) return;
                  auth.clearControllers();
                  context.go(isRegister ? '/user_signup' : '/login');
                },
              ),
              const SizedBox(height: 20),
              AnimatedSize(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  switchInCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.03),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey(widget.register),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.register) ...[
                        Text(
                          'အကောင့်အမျိုးအစား ရွေးချယ်ပါ',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final stackRoles =
                                constraints.maxWidth < 300 ||
                                MediaQuery.textScalerOf(context).scale(14) > 20;
                            final donorCard = _RoleOptionCard(
                              label: 'အလှူရှင်',
                              icon: Icons.volunteer_activism_outlined,
                              selected: !_monk,
                              onTap: () => setState(() => _monk = false),
                            );
                            final monkCard = _RoleOptionCard(
                              label: 'သံဃာတော်',
                              icon: Icons.temple_buddhist_outlined,
                              selected: _monk,
                              onTap: () => setState(() => _monk = true),
                            );
                            if (stackRoles) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  donorCard,
                                  const SizedBox(height: 10),
                                  monkCard,
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: donorCard),
                                const SizedBox(width: 12),
                                Expanded(child: monkCard),
                              ],
                            );
                          },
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
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+]'),
                            ),
                          ],
                          validator: (v) {
                            if (v != null &&
                                v.trim().isNotEmpty &&
                                !RegExp(
                                  r'^\+?[0-9]{7,15}$',
                                ).hasMatch(v.trim())) {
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
                        textInputAction: widget.register
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: widget.register
                            ? null
                            : (_) => _submit(),
                        autofillHints: widget.register
                            ? const [AutofillHints.newPassword]
                            : const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'စကားဝှက်',
                          helperText: widget.register
                              ? 'အနည်းဆုံး ၆ လုံး (အင်္ဂလိပ်စာလုံးနှင့် သင်္ကေတ)'
                              : null,
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'စကားဝှက် ပြရန်'
                                : 'စကားဝှက် ဝှက်ရန်',
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'ကျေးဇူးပြု၍ စကားဝှက် ဖြည့်စွက်ပေးပါ။';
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
                          obscureText: _obscureConfirm,
                          textInputAction: _monk
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onFieldSubmitted: _monk ? null : (_) => _submit(),
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            labelText: 'စကားဝှက် အတည်ပြုရန်',
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirm
                                  ? 'စကားဝှက် ပြရန်'
                                  : 'စကားဝှက် ဝှက်ရန်',
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                          ),
                          validator: (v) => v != auth.passwordController.text
                              ? 'စကားဝှက်နှစ်ခု တူညီမှု မရှိပါ။'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        AnimatedSize(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: _monk
                              ? Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    14,
                                    14,
                                    2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer.withValues(
                                      alpha: dark ? 0.22 : 0.35,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.temple_buddhist_outlined,
                                            size: 18,
                                            color: scheme.onPrimaryContainer,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'ကျောင်းတိုက်အချက်အလက်',
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                    color: scheme
                                                        .onPrimaryContainer,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      _field(
                                        'ကျောင်းတိုက်အမည်',
                                        auth.monasteryNameController,
                                        required: true,
                                      ),
                                      _field(
                                        'ကျောင်းတိုက်လိပ်စာ',
                                        auth.monasteryAddressController,
                                        required: true,
                                        textInputAction: TextInputAction.done,
                                        onSubmitted: (_) => _submit(),
                                      ),
                                    ],
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                      Obx(() {
                        final busy =
                            auth.isLoading.value || auth.isOtpLoading.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TactileFeedbackWrapper(
                              enabled: !busy,
                              child: FilledButton(
                                onPressed: busy ? null : _submit,
                                child: busy
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onPrimary,
                                        ),
                                      )
                                    : Text(
                                        widget.register
                                            ? 'အကောင့်ဖွင့်ရန်'
                                            : 'ဝင်ရောက်ရန်',
                                      ),
                              ),
                            ),
                            if (busy)
                              Semantics(
                                liveRegion: true,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    widget.register
                                        ? 'အတည်ပြုကုဒ် ပို့နေသည်…'
                                        : 'ဝင်ရောက်နေသည်…',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final frostedCard = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: useFrost
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: formCardContent,
            )
          : formCardContent,
    );

    return Scaffold(
      body: AuthGradientBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: AppLogo(size: 88)),
                        const SizedBox(height: 14),
                        Text(
                          'Hsum Chaint (ဆွမ်းချိုင့်)',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'သဒ္ဓါတရားဖြင့် ဆွမ်းကပ်လှူကြပါစို့',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 22),
                        FadeTransition(
                          opacity: _riseCurve,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: ScaleTransition(
                              scale: _scaleAnimation,
                              child: frostedCard,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 12,
                child: Obx(() {
                  final isDark = themeController.isDarkMode;
                  final button = DecoratedBox(
                    decoration: BoxDecoration(
                      color: glassColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: glassBorder),
                    ),
                    child: IconButton(
                      tooltip: isDark
                          ? 'နေ့အလင်းသို့ ပြောင်းရန်'
                          : 'ညမှောင်သို့ ပြောင်းရန်',
                      onPressed: themeController.toggleTheme,
                      icon: Icon(
                        isDark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        color: scheme.onSurface,
                      ),
                    ),
                  );
                  return ClipOval(
                    child: useFrost
                        ? BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                            child: button,
                          )
                        : button,
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool required = false,
    TextInputType keyboard = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
    Iterable<String>? autofillHints,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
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
      final otpSent = await auth.requestRegisterOtp(email);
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

class _AuthModeSwitcher extends StatelessWidget {
  final bool register;
  final ValueChanged<bool> onChanged;
  const _AuthModeSwitcher({required this.register, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final trackColor = dark
        ? scheme.surfaceContainerHighest.withValues(alpha: 0.45)
        : scheme.outlineVariant.withValues(alpha: 0.65);

    Widget segment(String label, bool targetValue) {
      final active = register == targetValue;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(targetValue),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                style:
                    theme.textTheme.labelLarge?.copyWith(
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                    ) ??
                    const TextStyle(),
                child: Text(label, maxLines: 1),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
            alignment: register ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.22 : 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [segment('ဝင်ရန်', false), segment('အကောင့်သစ်', true)],
          ),
        ],
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _RoleOptionCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bgColor = selected
        ? scheme.primaryContainer
        : (dark ? const Color(0xFF2C2520) : scheme.surfaceContainerLow);
    final borderColor = selected
        ? scheme.primary.withValues(alpha: 0.45)
        : scheme.outline.withValues(alpha: dark ? 0.22 : 0.14);
    return TactileFeedbackWrapper(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: borderColor, width: selected ? 1.2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
