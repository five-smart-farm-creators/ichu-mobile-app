import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/application/services/language_service.dart';
import '../../shared/infrastructure/i18n/generated/app_localizations.dart';
import '../../shared/presentation/widgets/language_menu.dart';
import '../theme/ichu_colors.dart';
import 'adaptive_layout.dart';

// Tablets widen ordinary pages so they do not read as a phone-width column.
const _tabletContentWidth = 960.0;

/// Shared public layout; content scrolls rather than clipping at large text sizes.
final class PublicShell extends StatelessWidget {
  const PublicShell({
    super.key,
    required this.language,
    required this.child,
    this.showBackButton = false,
    this.onBack,
    this.backLabel,
    this.maxContentWidth = 640,
    this.scrollBody = true,
    this.embedded = false,
  });

  final LanguageService language;
  final Widget child;
  final bool showBackButton;
  final VoidCallback? onBack;
  final String? backLabel;
  final double maxContentWidth;
  // Two-pane pages scroll per pane, so the body fills the remaining height.
  final bool scrollBody;
  // Embedded pages sit inside another page's pane, which owns the chrome.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final contentWidth = !embedded && useTwoPanes(context)
        ? math.max(maxContentWidth, _tabletContentWidth)
        : maxContentWidth;
    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: contentWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              scrollBody ? child : Expanded(child: child),
              if (!embedded) ...[
                const SizedBox(height: 28),
                Text(
                  strings.copyright(DateTime.now().year),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: IchuColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (embedded) return content;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.max(720.0, contentWidth),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    children: [
                      if (showBackButton)
                        IconButton(
                          tooltip: backLabel ?? strings.termsBack,
                          onPressed:
                              onBack ?? () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back),
                        ),
                      Expanded(
                        child: Semantics(
                          label: strings.appTitle,
                          excludeSemantics: true,
                          child: Row(
                            children: [
                              Image.asset(
                                'assets/images/ichu_mark.png',
                                width: 28,
                                height: 38,
                                cacheWidth: 112,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ICHU',
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    Text(
                                      'SmartFarm',
                                      style: theme.textTheme.labelMedium!
                                          .copyWith(color: IchuColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      LanguageMenu(language: language),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: scrollBody
                  ? SingleChildScrollView(child: content)
                  : content,
            ),
          ],
        ),
      ),
    );
  }
}
