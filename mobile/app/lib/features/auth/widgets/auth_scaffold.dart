import 'package:flutter/material.dart';

import '../data/auth_constants.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF27223D), Color(0xFF161925), Color(0xFF0E1016)]
                : const [Color(0xFF6F4AE7), Color(0xFF8B73F8), Color(0xFFF5F6FA)],
            stops: const [0, 0.42, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AuthDimensions.pageHorizontalPadding,
                vertical: AuthDimensions.pageVerticalPadding,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AuthDimensions.maxContentWidth,
                ),
                child: Column(
                  children: [
                    Container(
                      height: 82,
                      width: 82,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: isDark ? 0.16 : 0.9,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        size: 44,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AuthDimensions.cardRadius,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(
                          AuthDimensions.pageHorizontalPadding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: theme.textTheme.headlineMedium),
                            const SizedBox(height: AuthDimensions.smallSpacing),
                            Text(subtitle, style: theme.textTheme.bodyMedium),
                            const SizedBox(height: AuthDimensions.sectionSpacing),
                            child,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
