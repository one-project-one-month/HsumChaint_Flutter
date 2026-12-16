import '../../../presentation/widgets/app_logo.dart';
import 'package:flutter/material.dart';

/// Shared styling used across authentication screens to avoid duplicate
/// widget definitions. The layout and colors mirror the original designs.
abstract final class AuthColors {
  static const Color background = Color(0xFFF6F2EC);
  static const Color brand = Color(0xFFA14F06);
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
