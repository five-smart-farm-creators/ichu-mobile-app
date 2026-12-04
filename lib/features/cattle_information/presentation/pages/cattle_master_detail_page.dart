import 'package:flutter/material.dart';

import '../../../../core/layout/public_shell.dart';
import '../../../../shared/application/services/language_service.dart';
import '../../../../shared/infrastructure/i18n/generated/app_localizations.dart';
import '../../application/services/cattle_management_service.dart';
import '../../application/services/cattle_read_service.dart';
import 'cattle_list_page.dart';
import 'cattle_profile_page.dart';

/// Tablet view that keeps the herd list visible beside the selected profile.
final class CattleMasterDetailPage extends StatefulWidget {
  const CattleMasterDetailPage({
    super.key,
    required this.language,
    required this.service,
    required this.onBack,
    required this.onOpenRanches,
    required this.onOpenMonitoring,
    this.management,
  });

  final LanguageService language;
  final CattleReadService service;
  final CattleManagementService? management;
  final VoidCallback onBack;
  final VoidCallback onOpenRanches;
  final ValueChanged<String> onOpenMonitoring;

  @override
  State<CattleMasterDetailPage> createState() => _CattleMasterDetailPageState();
}

final class _CattleMasterDetailPageState extends State<CattleMasterDetailPage> {
  // Kept in this page, so choosing an animal never changes the route.
  String? _selectedCattleId;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final selectedCattleId = _selectedCattleId;
    return PublicShell(
      language: widget.language,
      showBackButton: true,
      onBack: widget.onBack,
      backLabel: strings.cattleBackAccount,
      maxContentWidth: 1280,
      scrollBody: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: CattleListPage(
              language: widget.language,
              service: widget.service,
              management: widget.management,
              embedded: true,
              onBack: widget.onBack,
              onOpenRanches: widget.onOpenRanches,
              onOpenCattle: (id) => setState(() => _selectedCattleId = id),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 3,
            child: selectedCattleId == null
                ? Center(child: Text(strings.cattleSelectPrompt))
                : CattleProfilePage(
                    language: widget.language,
                    service: widget.service,
                    management: widget.management,
                    embedded: true,
                    cattleId: selectedCattleId,
                    onBack: () => setState(() => _selectedCattleId = null),
                    onOpenRanches: widget.onOpenRanches,
                    onOpenMonitoring: widget.onOpenMonitoring,
                  ),
          ),
        ],
      ),
    );
  }
}
