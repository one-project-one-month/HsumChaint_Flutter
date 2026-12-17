import '../../../core/theme/app_theme.dart';
import '../../../presentation/widgets/app_logo.dart';
import 'package:flutter/material.dart';

/// Shared styling used across authentication screens to avoid duplicate
/// widget definitions. The layout and colors mirror the original designs.
abstract final class AuthColors {
  static const Color background = Color(0xFFF6F2EC);
  static const Color brand = AppColors.primary;
  static const Color glow = Color(0xFFF2CC87);
  static const Color fieldBorder = Color(0xFF8A7868);
  static const Color hint = Color(0xFF706862);
  static const Color required = Color(0xFFFF4D4F);
}

BoxDecoration authTopGlowDecoration(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final glow = dark ? const Color(0xFF6B3E15) : AuthColors.glow;
  return BoxDecoration(
    gradient: RadialGradient(
      center: const Alignment(0, -1.2),
      radius: 1.15,
      colors: [
        glow.withValues(alpha: dark ? 0.42 : 0.85),
        glow.withValues(alpha: dark ? 0.16 : 0.35),
        glow.withValues(alpha: 0),
      ],
      stops: const [0.2, 0.72, 1.0],
    ),
  );
}

/// Layered warm saffron/amber atmospheric gradient background (Ethereal Silk)
/// shared across authentication screens in both Light and Dark modes.
class AuthGradientBackground extends StatelessWidget {
  const AuthGradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF171412) : const Color(0xFFFBF4E6),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.24, 0.08),
                  radius: 0.92,
                  colors: dark
                      ? [
                          const Color(0xFFEA580C).withValues(alpha: 0.36),
                          const Color(0xFFB45309).withValues(alpha: 0.18),
                          Colors.transparent,
                        ]
                      : [
                          const Color(0xFFEA580C).withValues(alpha: 0.68),
                          const Color(0xFFF97316).withValues(alpha: 0.42),
                          Colors.transparent,
                        ],
                  stops: const [0.0, 0.42, 0.78],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.12, 0.78),
                  radius: 1.05,
                  colors: dark
                      ? [
                          const Color(0xFFD97706).withValues(alpha: 0.28),
                          const Color(0xFF78350F).withValues(alpha: 0.14),
                          Colors.transparent,
                        ]
                      : [
                          const Color(0xFFFB923C).withValues(alpha: 0.85),
                          const Color(0xFFFDBA74).withValues(alpha: 0.54),
                          Colors.transparent,
                        ],
                  stops: const [0.0, 0.50, 0.86],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.52, -0.32),
                  radius: 0.88,
                  colors: dark
                      ? [
                          const Color(0xFFF3B66B).withValues(alpha: 0.14),
                          Colors.transparent,
                        ]
                      : [
                          const Color(0xFFFDBA74).withValues(alpha: 0.62),
                          Colors.transparent,
                        ],
                  stops: const [0.0, 0.76],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class AuthPageScaffold extends StatelessWidget {
  const AuthPageScaffold({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 24),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                child: SingleChildScrollView(padding: padding, child: child),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthPageHeader extends StatelessWidget {
  const AuthPageHeader({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        IconButton(
          tooltip: 'နောက်သို့',
          onPressed: onBack,
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: scheme.onSurface,
            size: 22,
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }
}

class AuthLogo extends StatelessWidget {
  const AuthLogo({super.key, this.size = 150});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(size: size),
        const SizedBox(height: 6),
        Text(
          'ဆွမ်းချိုင့်',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: scheme.primary,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }
}

class AuthSectionTitle extends StatelessWidget {
  const AuthSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    );
  }
}

class AuthFieldLabel extends StatelessWidget {
  const AuthFieldLabel(
    this.text, {
    super.key,
    this.required = false,
    this.trailing,
  });

  final String text;
  final bool required;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RichText(
      text: TextSpan(
        text: text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(
                color: scheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (trailing != null)
            TextSpan(
              text: ' ($trailing)',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
    );
  }
}
