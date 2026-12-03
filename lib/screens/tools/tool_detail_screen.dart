import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tools/tools_cubit.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../core/widgets/remote_image_box.dart';
import '../../models/tool_item.dart';
import '../../models/usage_record.dart';
import '../../repositories/tools_repository.dart';
import '../history/history_screen.dart';
import '../home/home_dashboard_screen.dart';
import '../locations/storage_locations_screen.dart';
import '../profile/profile_screen.dart';
import 'tool_action_dialogs.dart';
import 'tool_form_screen.dart';
import 'tools_list_screen.dart';

/// Екран детальної інформації про інструмент (S-07, FR-07, FR-10).
/// Реактивно отримує дані з [ToolsCubit] та історію з [ToolsRepository] (Cloud Firestore),
/// відображає хмарне фото інструмента через [RemoteImageBox] / CachedNetworkImage.
class ToolDetailScreen extends StatefulWidget {
  final ToolItem tool;

  const ToolDetailScreen({super.key, required this.tool});

  @override
  State<ToolDetailScreen> createState() => _ToolDetailScreenState();
}

class _ToolDetailScreenState extends State<ToolDetailScreen> {
  late ToolItem _fallbackTool;

  @override
  void initState() {
    super.initState();
    _fallbackTool = widget.tool;
  }

  ToolItem _currentTool(BuildContext context) {
    final tools = context.watch<ToolsCubit>().state.tools;
    return tools.firstWhere(
      (t) => t.id == widget.tool.id,
      orElse: () => _fallbackTool,
    );
  }

  void _onRailSelect(int index) {
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const HomeDashboardScreen()),
      );
    } else if (index == 1) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const ToolsListScreen()),
      );
    } else if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
            builder: (_) => const StorageLocationsScreen()),
      );
    } else if (index == 3) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
      );
    }
  }

  Future<void> _handleEdit(ToolItem tool) async {
    final updated = await Navigator.of(context).push<ToolItem?>(
      MaterialPageRoute<ToolItem?>(
        builder: (_) => ToolFormScreen(tool: tool),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _fallbackTool = updated);
    }
  }

  Future<void> _handleDelete(ToolItem tool) async {
    final deleted = await ToolActionDialogs.showDeleteDialog(context, tool);
    if (deleted && mounted) {
      Navigator.of(context).pop(null);
    }
  }

  Future<void> _handleLoanOrReturn(ToolItem tool) async {
    final updated = await ToolActionDialogs.showLoanDialog(context, tool);
    if (updated != null && mounted) {
      setState(() => _fallbackTool = updated);
    }
  }

  Future<void> _handleChangeCondition(ToolItem tool) async {
    final updated =
        await ToolActionDialogs.showChangeConditionDialog(context, tool);
    if (updated != null && mounted) {
      setState(() => _fallbackTool = updated);
    }
  }

  static IconData _getToolIcon(String category) {
    final cat = category.toLowerCase();
    if (cat.contains('електро') ||
        cat.contains('дриль') ||
        cat.contains('болгарка') ||
        cat.contains('лобзик')) {
      return Icons.electric_bolt_rounded;
    } else if (cat.contains('ручн') ||
        cat.contains('викрут') ||
        cat.contains('молот')) {
      return Icons.handyman_rounded;
    } else if (cat.contains('вимір') ||
        cat.contains('рівень') ||
        cat.contains('рулет')) {
      return Icons.square_foot_rounded;
    }
    return Icons.construction_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final tool = _currentTool(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWidescreen = constraints.maxWidth >= 900;
        if (isWidescreen) {
          return _buildWidescreenLayout(context, tool);
        }
        return _buildMobileLayout(context, tool);
      },
    );
  }

  // ================= 1. ДЕСКТОПНИЙ МАКЕТ =================
  Widget _buildWidescreenLayout(BuildContext context, ToolItem tool) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Row(
          children: [
            AppNavigationRail(
              selectedIndex: 1,
              onDestinationSelected: _onRailSelect,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).pop(tool),
                              icon: const Icon(Icons.arrow_back_rounded,
                                  size: 18),
                              label: const Text('Назад до каталогу'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF191C1C),
                                side:
                                    const BorderSide(color: Color(0xFFDCE5E3)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const Spacer(),
                            OutlinedButton.icon(
                              onPressed: () => _handleEdit(tool),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Редагувати'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryTeal,
                                side: const BorderSide(
                                    color: AppTheme.primaryTeal),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: () => _handleDelete(tool),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: const Text('Видалити'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFBA1A1A),
                                side:
                                    const BorderSide(color: Color(0xFFBA1A1A)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 380,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildImageCard(tool),
                                  const SizedBox(height: 20),
                                  _buildActionButtons(tool),
                                  const SizedBox(height: 20),
                                  _buildTechnicalBadgeCard(tool),
                                ],
                              ),
                            ),
                            const SizedBox(width: 32),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tool.name,
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF191C1C),
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryTeal
                                              .withValues(alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          tool.category,
                                          style: const TextStyle(
                                            color: AppTheme.primaryTeal,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: tool.status ==
                                                  ToolStatus.available
                                              ? AppTheme.statusAvailableBg
                                              : (tool.status ==
                                                      ToolStatus.loaned
                                                  ? AppTheme.statusLoanedBg
                                                  : AppTheme.statusRepairBg),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          tool.statusTitle,
                                          style: TextStyle(
                                            color: tool.status ==
                                                    ToolStatus.available
                                                ? AppTheme.statusAvailableColor
                                                : (tool.status ==
                                                        ToolStatus.loaned
                                                    ? AppTheme.statusLoanedColor
                                                    : AppTheme
                                                        .statusRepairColor),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  _buildDescriptionCard(tool),
                                  const SizedBox(height: 20),
                                  _buildSpecsGrid(tool),
                                  const SizedBox(height: 20),
                                  if (tool.status == ToolStatus.loaned) ...[
                                    _buildLoanInfoCard(tool),
                                    const SizedBox(height: 20),
                                  ],
                                  _buildHistorySection(tool),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= 2. МОБІЛЬНИЙ МАКЕТ =================
  Widget _buildMobileLayout(BuildContext context, ToolItem tool) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(tool),
        ),
        title: Text(
          tool.name,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Редагувати',
            onPressed: () => _handleEdit(tool),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Видалити',
            onPressed: () => _handleDelete(tool),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildImageCard(tool, isMobile: true),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tool.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF191C1C),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDDE7E5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tool.condition,
                          style: const TextStyle(
                            color: Color(0xFF2A3A38),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: tool.status == ToolStatus.available
                              ? AppTheme.statusAvailableBg
                              : (tool.status == ToolStatus.loaned
                                  ? AppTheme.statusLoanedBg
                                  : AppTheme.statusRepairBg),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tool.statusTitle,
                          style: TextStyle(
                            color: tool.status == ToolStatus.available
                                ? AppTheme.statusAvailableColor
                                : (tool.status == ToolStatus.loaned
                                    ? AppTheme.statusLoanedColor
                                    : AppTheme.statusRepairColor),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildSpecsGrid(tool, isMobile: true),
                  const SizedBox(height: 24),
                  _buildActionButtons(tool),
                  const SizedBox(height: 24),
                  _buildHistorySection(tool),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ДОПОМІЖНІ ВІДЖЕТИ =================
  Widget _buildImageCard(ToolItem tool, {bool isMobile = false}) {
    final hasPhoto = tool.photoUrl != null && tool.photoUrl!.isNotEmpty;
    final placeholder = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isMobile ? 80 : 96,
            height: isMobile ? 80 : 96,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.16),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                _getToolIcon(tool.category),
                size: isMobile ? 42 : 52,
                color: AppTheme.primaryTeal,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              tool.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF191C1C),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tool.category,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryTeal.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );

    return Container(
      width: double.infinity,
      height: isMobile ? 220 : 260,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE8F4F2), Color(0xFFD2EBE6)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBEDFD8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPhoto)
            RemoteImageBox(
              imageUrl: tool.photoUrl,
              fit: BoxFit.cover,
              fallback: placeholder,
            )
          else
            placeholder,
          Positioned(
            top: 14,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    tool.condition.toLowerCase().contains('ремонт') ||
                            tool.status == ToolStatus.inRepair
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 15,
                    color: tool.condition.toLowerCase().contains('ремонт') ||
                            tool.status == ToolStatus.inRepair
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF16A34A),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    tool.condition,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: tool.condition.toLowerCase().contains('ремонт') ||
                              tool.status == ToolStatus.inRepair
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF191C1C),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 14,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: tool.status == ToolStatus.available
                    ? AppTheme.statusAvailableBg
                    : (tool.status == ToolStatus.loaned
                        ? AppTheme.statusLoanedBg
                        : AppTheme.statusRepairBg),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                tool.statusTitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: tool.status == ToolStatus.available
                      ? AppTheme.statusAvailableColor
                      : (tool.status == ToolStatus.loaned
                          ? AppTheme.statusLoanedColor
                          : AppTheme.statusRepairColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(ToolItem tool) {
    final isLoaned = tool.status == ToolStatus.loaned;
    final isRepair = tool.status == ToolStatus.inRepair;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: isRepair
                ? () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Інструмент перебуває в ремонті і наразі недоступний для видачі.'),
                        backgroundColor: Color(0xFFBA1A1A),
                      ),
                    );
                  }
                : () => _handleLoanOrReturn(tool),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isRepair ? Colors.grey.shade400 : AppTheme.primaryTeal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(isLoaned
                ? Icons.assignment_return_rounded
                : (isRepair
                    ? Icons.build_circle_outlined
                    : Icons.swap_horiz_rounded)),
            label: Text(
              isLoaned
                  ? 'Повернути в комору'
                  : (isRepair
                      ? 'В ремонті (видача недоступна)'
                      : 'Видати інструмент'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => _handleChangeCondition(tool),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryTeal,
              side: const BorderSide(color: AppTheme.primaryTeal, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.health_and_safety_outlined, size: 20),
            label: const Text(
              'Змінити технічний стан',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTechnicalBadgeCard(ToolItem tool) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Технічний паспорт',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF191C1C),
            ),
          ),
          const SizedBox(height: 12),
          _buildCompactInfoRow(
            icon: Icons.qr_code_2_rounded,
            label: 'Серійний номер',
            value: tool.serialNumber ?? 'Не вказано',
          ),
          const Divider(height: 16),
          _buildCompactInfoRow(
            icon: Icons.calendar_today_rounded,
            label: 'Дата придбання',
            value: tool.purchaseDate ?? 'Не вказано',
          ),
          const Divider(height: 16),
          const _WarrantyRow(),
        ],
      ),
    );
  }

  Widget _buildCompactInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            Text(value,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF191C1C))),
          ],
        ),
      ],
    );
  }

  Widget _buildDescriptionCard(ToolItem tool) {
    final text = tool.description.isNotEmpty
        ? tool.description
        : 'Потужний професійний інструмент для побутових ремонтних та будівельних робіт у домашній майстерні.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Опис інструмента',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF191C1C),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF4A5654),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecsGrid(ToolItem tool, {bool isMobile = false}) {
    final items = [
      _SpecItem(
        icon: Icons.warehouse_rounded,
        title: 'Місце зберігання',
        value: tool.location,
        color: AppTheme.primaryTeal,
      ),
      _SpecItem(
        icon: Icons.category_rounded,
        title: 'Категорія',
        value: tool.category,
        color: const Color(0xFF2563EB),
      ),
      _SpecItem(
        icon: Icons.health_and_safety_rounded,
        title: 'Технічний стан',
        value: tool.condition,
        color: const Color(0xFF16A34A),
      ),
      _SpecItem(
        icon: Icons.notes_rounded,
        title: 'Нотатки',
        value: tool.notes ?? 'Немає приміток',
        color: const Color(0xFFD97706),
      ),
    ];

    if (isMobile) {
      return Column(
        children: items
            .map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildSpecCard(it),
                ))
            .toList(),
      );
    }

    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              _buildSpecCard(items[0]),
              const SizedBox(height: 12),
              _buildSpecCard(items[2]),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              _buildSpecCard(items[1]),
              const SizedBox(height: 12),
              _buildSpecCard(items[3]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSpecCard(_SpecItem item) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(
                  item.value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF191C1C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoanInfoCard(ToolItem tool) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.outbox_rounded, color: Color(0xFFD97706), size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Видано: ${tool.loanedTo ?? "Сусід"}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Очікуваний термін повернення: ${tool.expectedReturnDate ?? "не вказано"}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(ToolItem tool) {
    final repo = context.read<ToolsRepository>();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Історія використання',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF191C1C),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HistoryScreen(),
                    ),
                  );
                },
                child: const Text('Вся історія'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<UsageRecord>>(
            stream: repo.watchHistory(),
            builder: (context, snapshot) {
              final all = snapshot.data ?? const <UsageRecord>[];
              final records =
                  all.where((r) => r.toolId == tool.id).take(5).toList();
              if (records.isEmpty) {
                return Text(
                  'Поки що подій для цього інструмента не зафіксовано.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < records.length; i++) ...[
                    if (i > 0) const Divider(height: 16),
                    _buildHistoryRecordRow(records[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryRecordRow(UsageRecord record) {
    final (icon, color, bg) = switch (record.action) {
      UsageAction.added => (
          Icons.add_circle_outline_rounded,
          AppTheme.primaryTeal,
          const Color(0xFFE6F4F1),
        ),
      UsageAction.loaned => (
          Icons.outbox_rounded,
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
        ),
      UsageAction.returned => (
          Icons.assignment_return_rounded,
          const Color(0xFF16A34A),
          const Color(0xFFDCFCE7),
        ),
      UsageAction.edited => (
          Icons.edit_note_rounded,
          const Color(0xFF2563EB),
          const Color(0xFFDBEAFE),
        ),
      UsageAction.deleted => (
          Icons.delete_outline_rounded,
          const Color(0xFFDC2626),
          const Color(0xFFFEE2E2),
        ),
    };
    String two(int n) => n.toString().padLeft(2, '0');
    final d = record.timestamp;
    final date =
        '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';

    return _buildHistoryItem(
      icon: icon,
      color: color,
      bgColor: bg,
      title: record.action.title,
      subtitle: record.details ?? toolConditionLabel(record),
      date: date,
    );
  }

  String toolConditionLabel(UsageRecord r) =>
      r.conditionAfter != null ? 'Стан: ${r.conditionAfter}' : 'Операція';

  Widget _buildHistoryItem({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required String title,
    required String subtitle,
    required String date,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF191C1C),
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        Text(
          date,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
      ],
    );
  }
}

class _WarrantyRow extends StatelessWidget {
  const _WarrantyRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.cloud_done_outlined, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Синхронізація',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            const Text(
              'Cloud Firestore (реальний час)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF191C1C),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SpecItem {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  _SpecItem({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });
}
