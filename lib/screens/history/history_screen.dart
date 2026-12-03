import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/history/history_cubit.dart';
import '../../blocs/load_status.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../models/usage_record.dart';
import '../../repositories/tools_repository.dart';
import '../home/home_dashboard_screen.dart';
import '../locations/storage_locations_screen.dart';
import '../profile/profile_screen.dart';
import '../tools/tools_list_screen.dart';

/// Екран «Вся історія»: адаптивний дизайн (Widescreen + Mobile),
/// інтегрований з HistoryCubit, розширеними статистичними картками та фільтрами.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => HistoryCubit(ctx.read<ToolsRepository>())..load(),
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatefulWidget {
  const _HistoryView();

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  static String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final months = [
      '',
      'січ',
      'лют',
      'бер',
      'квіт',
      'трав',
      'черв',
      'лип',
      'серп',
      'вер',
      'жовт',
      'лист',
      'груд'
    ];
    final m = (d.month >= 1 && d.month <= 12) ? months[d.month] : '${d.month}';
    return '${two(d.day)} $m ${d.year}, ${two(d.hour)}:${two(d.minute)}';
  }

  static IconData _icon(UsageAction a) {
    switch (a) {
      case UsageAction.added:
        return Icons.add_circle_outline_rounded;
      case UsageAction.loaned:
        return Icons.outbox_rounded;
      case UsageAction.returned:
        return Icons.assignment_return_rounded;
      case UsageAction.edited:
        return Icons.edit_note_rounded;
      case UsageAction.deleted:
        return Icons.delete_outline_rounded;
    }
  }

  static Color _actionColor(UsageAction a) {
    switch (a) {
      case UsageAction.added:
        return AppTheme.primaryTeal;
      case UsageAction.loaned:
        return const Color(0xFFD97706); // Warm Amber
      case UsageAction.returned:
        return const Color(0xFF16A34A); // Green
      case UsageAction.edited:
        return const Color(0xFF2563EB); // Blue
      case UsageAction.deleted:
        return const Color(0xFFDC2626); // Red
    }
  }

  static Color _actionBgColor(UsageAction a) {
    switch (a) {
      case UsageAction.added:
        return const Color(0xFFE6F4F1);
      case UsageAction.loaned:
        return const Color(0xFFFEF3C7);
      case UsageAction.returned:
        return const Color(0xFFDCFCE7);
      case UsageAction.edited:
        return const Color(0xFFDBEAFE);
      case UsageAction.deleted:
        return const Color(0xFFFEE2E2);
    }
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
        MaterialPageRoute<void>(builder: (_) => const StorageLocationsScreen()),
      );
    } else if (index == 3) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWidescreen = constraints.maxWidth >= 900;
        if (isWidescreen) {
          return _buildWidescreenLayout(context);
        }
        return _buildMobileLayout(context);
      },
    );
  }

  // ================= 1. ДЕСКТОПНИЙ МАКЕТ =================
  Widget _buildWidescreenLayout(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Row(
          children: [
            AppNavigationRail(
              selectedIndex: 0,
              onDestinationSelected: _onRailSelect,
            ),
            Expanded(
              child: BlocBuilder<HistoryCubit, HistoryState>(
                builder: (context, state) {
                  final all = state.records;
                  final visible = state.visible;

                  final loanedCount =
                      all.where((r) => r.action == UsageAction.loaned).length;
                  final returnedCount =
                      all.where((r) => r.action == UsageAction.returned).length;
                  final addedCount =
                      all.where((r) => r.action == UsageAction.added).length;

                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1040),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Верхня панель дій з кнопкою "Назад"
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => Navigator.of(context).maybePop(),
                                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                                  label: const Text('Назад до Дашборду'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF191C1C),
                                    side: const BorderSide(color: Color(0xFFDCE5E3)),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton.outlined(
                                  tooltip: 'Оновити історію',
                                  icon: const Icon(Icons.refresh_rounded),
                                  onPressed: () =>
                                      context.read<HistoryCubit>().load(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Заголовок сторінки
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryTeal.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.history_rounded,
                                    color: AppTheme.primaryTeal,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Історія використання',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF191C1C),
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Повний журнал операцій видачі, повернення та життєвого циклу інструментів',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Статистичні картки зверху
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSummaryCard(
                                    title: 'Всього записів',
                                    value: '${all.length}',
                                    icon: Icons.list_alt_rounded,
                                    color: AppTheme.primaryTeal,
                                    bgColor: AppTheme.primaryTeal.withValues(alpha: 0.1),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildSummaryCard(
                                    title: 'Видано сусідам',
                                    value: '$loanedCount',
                                    icon: Icons.outbox_rounded,
                                    color: const Color(0xFFD97706),
                                    bgColor: const Color(0xFFFEF3C7),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildSummaryCard(
                                    title: 'Повернено',
                                    value: '$returnedCount',
                                    icon: Icons.assignment_return_rounded,
                                    color: const Color(0xFF16A34A),
                                    bgColor: const Color(0xFFDCFCE7),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildSummaryCard(
                                    title: 'Нових у коморі',
                                    value: '$addedCount',
                                    icon: Icons.add_circle_outline_rounded,
                                    color: const Color(0xFF2563EB),
                                    bgColor: const Color(0xFFDBEAFE),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),

                            // Фільтри подій
                            _buildFilterBar(context, state),
                            const SizedBox(height: 20),

                            // Контент: стан завантаження або список карток
                            if (state.status == LoadStatus.loading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 60),
                                child: Center(child: CircularProgressIndicator()),
                              )
                            else if (visible.isEmpty)
                              _buildEmptyState()
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: visible.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) =>
                                    _buildHistoryCard(visible[index]),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= 2. МОБІЛЬНИЙ МАКЕТ =================
  Widget _buildMobileLayout(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Історія використання',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Оновити',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<HistoryCubit>().load(),
          ),
        ],
      ),
      body: BlocBuilder<HistoryCubit, HistoryState>(
        builder: (context, state) {
          final visible = state.visible;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: _buildFilterBar(context, state),
                ),
              ),
              if (state.status == LoadStatus.loading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (visible.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildHistoryCard(visible[index]),
                      ),
                      childCount: visible.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ================= СТИЛІЗОВАНІ КОМПОНЕНТИ =================
  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF191C1C),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context, HistoryState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ChoiceChip(
            label: Text('Усі (${state.records.length})'),
            selected: state.filter == null,
            selectedColor: AppTheme.primaryTeal.withValues(alpha: 0.15),
            labelStyle: TextStyle(
              fontWeight:
                  state.filter == null ? FontWeight.bold : FontWeight.w500,
              color: state.filter == null
                  ? AppTheme.primaryTeal
                  : const Color(0xFF52605E),
            ),
            onSelected: (_) => context.read<HistoryCubit>().setFilter(null),
          ),
          for (final a in UsageAction.values) ...[
            ChoiceChip(
              avatar: Icon(_icon(a), size: 16, color: _actionColor(a)),
              label: Text(
                '${a.title} (${state.records.where((r) => r.action == a).length})',
              ),
              selected: state.filter == a,
              selectedColor: _actionBgColor(a),
              labelStyle: TextStyle(
                fontWeight:
                    state.filter == a ? FontWeight.bold : FontWeight.w500,
                color: state.filter == a
                    ? _actionColor(a)
                    : const Color(0xFF52605E),
              ),
              onSelected: (_) => context.read<HistoryCubit>().setFilter(a),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCard(UsageRecord r) {
    final color = _actionColor(r.action);
    final bgColor = _actionBgColor(r.action);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Акцентна іконка події
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_icon(r.action), color: color, size: 24),
          ),
          const SizedBox(width: 16),

          // Основна інформація
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.toolName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF191C1C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        r.action.title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (r.details != null && r.details!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.person_pin_circle_outlined,
                          size: 15, color: Colors.grey.shade600),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          r.details!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.access_time_rounded,
                        size: 14, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      _fmt(r.timestamp),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_toggle_off_rounded,
                size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text(
              'Записів в історії не знайдено',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF191C1C),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Спробуйте змінити фільтр або виконайте операцію з інструментом',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
