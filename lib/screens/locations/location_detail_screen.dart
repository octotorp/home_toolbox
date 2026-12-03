import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/locations/locations_cubit.dart';
import '../../blocs/tools/tools_cubit.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../models/storage_location.dart';
import '../../models/tool_item.dart';
import '../home/home_dashboard_screen.dart';
import '../profile/profile_screen.dart';
import '../tools/tool_detail_screen.dart';
import '../tools/tools_list_screen.dart';
import 'location_form_screen.dart';
import 'storage_locations_screen.dart';

/// Перегляд місця зберігання зі списком інструментів, що в ньому лежать (S-11, image11.png).
/// Адаптивний макет із підтримкою Widescreen та Mobile режимів.
class LocationDetailScreen extends StatelessWidget {
  final StorageLocation location;
  const LocationDetailScreen({super.key, required this.location});

  void _onRailSelect(BuildContext context, int index) {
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
        MaterialPageRoute<void>(builder: (_) => const StorageLocationsScreen()),
      );
    } else if (index == 3) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
      );
    }
  }

  Future<void> _delete(BuildContext context, StorageLocation current, int toolsCount) async {
    final messenger = ScaffoldMessenger.of(context);
    if (toolsCount > 0) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Неможливо видалити: спочатку перемістіть інструменти в інше місце'),
        backgroundColor: Color(0xFFBA1A1A),
      ));
      return;
    }
    final cubit = context.read<LocationsCubit>();
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити місце зберігання?'),
        content: Text('Місце «${current.title}» буде назавжди видалено.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFBA1A1A)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await cubit.delete(current);
      nav.pop();
    }
  }

  void _edit(BuildContext context, StorageLocation current) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocationFormScreen(location: current),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = context.select<LocationsCubit, StorageLocation>(
      (c) => c.state.locations.firstWhere((l) => l.id == location.id, orElse: () => location),
    );

    return BlocBuilder<ToolsCubit, ToolsState>(
      builder: (context, state) {
        final inside = state.tools
            .where((t) => t.location.toLowerCase().contains(current.title.toLowerCase()))
            .toList();

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWidescreen = constraints.maxWidth >= 900;
            if (isWidescreen) {
              return _buildWidescreenLayout(context, current, inside);
            }
            return _buildMobileLayout(context, current, inside);
          },
        );
      },
    );
  }

  // ================= 1. ДЕСКТОПНИЙ МАКЕТ =================
  Widget _buildWidescreenLayout(
      BuildContext context, StorageLocation current, List<ToolItem> inside) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Row(
          children: [
            AppNavigationRail(
              selectedIndex: 2,
              onDestinationSelected: (idx) => _onRailSelect(context, idx),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Верхній рядок дій
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                              label: const Text('Назад до списку місць'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF191C1C),
                                side: const BorderSide(color: Color(0xFFDCE5E3)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                            const Spacer(),
                            OutlinedButton.icon(
                              onPressed: () => _edit(context, current),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Редагувати'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryTeal,
                                side: const BorderSide(color: AppTheme.primaryTeal),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: () => _delete(context, current, inside.length),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: const Text('Видалити'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFBA1A1A),
                                side: const BorderSide(color: Color(0xFFBA1A1A)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Картка заголовка локації
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryTeal.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(
                                  Icons.warehouse_rounded,
                                  size: 34,
                                  color: AppTheme.primaryTeal,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      current.title,
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF191C1C),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      current.subtitle.isNotEmpty
                                          ? current.subtitle
                                          : 'Опис зони зберігання не вказано',
                                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppTheme.selectedItemBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Інструментів: ${inside.length}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryTeal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Список інструментів
                        const Text(
                          'Інструменти у цьому місці зберігання',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF191C1C),
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (inside.isEmpty)
                          _buildEmptyState()
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: inside.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 2.8,
                            ),
                            itemBuilder: (context, index) => _buildToolItemCard(context, inside[index]),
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
  Widget _buildMobileLayout(
      BuildContext context, StorageLocation current, List<ToolItem> inside) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(current.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Редагувати',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context, current),
          ),
          IconButton(
            tooltip: 'Видалити',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, current, inside.length),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2EBE9)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.warehouse_rounded, color: AppTheme.primaryTeal),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          current.title,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          current.subtitle.isNotEmpty ? current.subtitle : 'Без опису',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${inside.length} шт.',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryTeal),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Розміщені інструменти',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (inside.isEmpty)
              _buildEmptyState()
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: inside.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _buildToolItemCard(context, inside[index]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolItemCard(BuildContext context, ToolItem tool) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ToolDetailScreen(tool: tool)),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F4F2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.handyman_rounded, color: AppTheme.primaryTeal, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tool.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF191C1C),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tool.category,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: tool.status == ToolStatus.available
                    ? AppTheme.statusAvailableBg
                    : (tool.status == ToolStatus.loaned
                        ? AppTheme.statusLoanedBg
                        : AppTheme.statusRepairBg),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tool.statusTitle,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: tool.status == ToolStatus.available
                      ? AppTheme.statusAvailableColor
                      : (tool.status == ToolStatus.loaned
                          ? AppTheme.statusLoanedColor
                          : AppTheme.statusRepairColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE9)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text(
              'У цьому місці зберігання немає інструментів',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF191C1C)),
            ),
            const SizedBox(height: 4),
            Text(
              'Додайте новий інструмент або змініть локацію існуючого у каталозі',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
