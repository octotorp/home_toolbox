import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/tools/tools_cubit.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../core/widgets/stat_card.dart';
import '../../models/tool_item.dart';
import '../../models/usage_record.dart';
import '../../repositories/tools_repository.dart';
import '../history/history_screen.dart';
import '../locations/storage_locations_screen.dart';
import '../profile/profile_screen.dart';
import '../tools/tool_detail_screen.dart';
import '../tools/tool_form_screen.dart';
import '../tools/tools_list_screen.dart';

/// Головний екран (Dashboard) застосунку (S-05 мобільний, S-06 веб/десктоп, FR-08)
/// Повністю інтегрований із ToolsCubit, HistoryScreen та ToolFormScreen.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final int _navIndex = 0;

  void _onRailSelect(int index) {
    if (index == _navIndex) return;
    if (index == 1) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const ToolsListScreen()),
      );
    } else if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const StorageLocationsScreen()),
      );
    } else if (index == 3) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const ProfileScreen()),
      );
    }
  }

  void _openAddTool() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const ToolFormScreen()),
    );
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const HistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWidescreen = constraints.maxWidth >= 850;
        if (isWidescreen) {
          return _buildWidescreenLayout(context);
        }
        return _buildMobileLayout(context);
      },
    );
  }

  // --- 1. АЛЬБОМНИЙ / ВЕБ / НОУТБУК МАКЕТ ---
  Widget _buildWidescreenLayout(BuildContext context) {
    final toolsState = context.watch<ToolsCubit>().state;
    final allTools = toolsState.tools;
    final totalCount = allTools.length;
    final loanedTools = allTools.where((t) => t.status == ToolStatus.loaned).toList();
    final loanedCount = loanedTools.length;
    final inRepairCount = allTools.where((t) => t.status == ToolStatus.inRepair).length;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Row(
          children: [
            AppNavigationRail(
              selectedIndex: 0,
              onAddPressed: _openAddTool,
              onDestinationSelected: _onRailSelect,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Верхній бар: Заголовок, пошук та профіль
                    Row(
                      children: [
                        const Text(
                          'Домашня комора',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF191C1C),
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 32),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (context) => const ToolsListScreen(),
                                ),
                              );
                            },
                            child: Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8EFEF),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.search, color: Color(0xFF52605E), size: 22),
                                  SizedBox(width: 10),
                                  Text(
                                    'Пошук інструмента або місця зберігання...',
                                    style: TextStyle(
                                      color: Color(0xFF52605E),
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        // Аватар профілю
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const ProfileScreen(),
                              ),
                            );
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.statTotalBg,
                              border: Border.all(
                                color: AppTheme.primaryTeal,
                                width: 2,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'В',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF191C1C),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Статистичні картки
                    Row(
                      children: [
                        StatCard(
                          title: 'Усього інструментів',
                          count: '$totalCount',
                          backgroundColor: AppTheme.statTotalBg,
                          textColor: AppTheme.statTotalText,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const ToolsListScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 16),
                        StatCard(
                          title: 'Видано у позику',
                          count: '$loanedCount',
                          backgroundColor: AppTheme.statLoanedBg,
                          textColor: AppTheme.statLoanedText,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const ToolsListScreen(
                                  initialFilterStatus: ToolStatus.loaned,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 16),
                        StatCard(
                          title: 'Потребують ремонту',
                          count: '$inRepairCount',
                          backgroundColor: AppTheme.statRepairBg,
                          textColor: AppTheme.statRepairText,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const ToolsListScreen(
                                  initialFilterStatus: ToolStatus.inRepair,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Швидкі дії
                    Row(
                      children: [
                        const Text(
                          'Швидкі дії',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF191C1C),
                          ),
                        ),
                        const SizedBox(width: 16),
                        OutlinedButton.icon(
                          onPressed: _openAddTool,
                          icon: const Icon(Icons.add),
                          label: const Text('Додати інструмент'),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const ToolsListScreen(
                                  initialFilterStatus: ToolStatus.available,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.swap_horiz_rounded),
                          label: const Text('Видати сусіду'),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const StorageLocationsScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.warehouse_rounded),
                          label: const Text('Місця зберігання'),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: _openHistory,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryTeal,
                          ),
                          icon: const Icon(Icons.history_rounded),
                          label: const Text('Вся історія операцій'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Двоколонковий вміст: «Видано зараз» та «Остання історія»
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Ліва половина: Видано зараз
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFDCE5E3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Видано зараз',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF191C1C),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (context) => const ToolsListScreen(
                                              initialFilterStatus: ToolStatus.loaned,
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('Всі видані'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (loanedTools.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 24),
                                    child: Center(
                                      child: Text(
                                        'Наразі немає виданих інструментів',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    ),
                                  )
                                else
                                  ...loanedTools.take(3).map((tool) => _buildLoanItem(
                                        context,
                                        tool: tool,
                                        title: tool.name,
                                        borrower: tool.loanedTo ?? 'Сусід',
                                        term: tool.expectedReturnDate ?? 'Не вказано',
                                      )),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),

                        // Права половина: Остання історія
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFDCE5E3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Остання історія',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF191C1C),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _openHistory,
                                      child: const Text('Вся історія'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildLiveRecentHistory(context, limit: 3),
                              ],
                            ),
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

  // --- 2. МОБІЛЬНИЙ МАКЕТ ---
  Widget _buildMobileLayout(BuildContext context) {
    final toolsState = context.watch<ToolsCubit>().state;
    final allTools = toolsState.tools;
    final totalCount = allTools.length;
    final loanedTools = allTools.where((t) => t.status == ToolStatus.loaned).toList();
    final loanedCount = loanedTools.length;
    final inRepairCount = allTools.where((t) => t.status == ToolStatus.inRepair).length;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Домашня комора', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.primaryTeal,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Історія',
            icon: const Icon(Icons.history_rounded),
            onPressed: _openHistory,
          ),
          IconButton(
            tooltip: 'Пошук',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (context) => const ToolsListScreen()),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: _onRailSelect,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Дашборд'),
          NavigationDestination(icon: Icon(Icons.handyman_outlined), selectedIcon: Icon(Icons.handyman), label: 'Каталог'),
          NavigationDestination(icon: Icon(Icons.warehouse_outlined), selectedIcon: Icon(Icons.warehouse), label: 'Місця'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Профіль'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddTool,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Статистичні картки
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Усього',
                      count: '$totalCount',
                      backgroundColor: AppTheme.statTotalBg,
                      textColor: AppTheme.statTotalText,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (context) => const ToolsListScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatCard(
                      title: 'Видано',
                      count: '$loanedCount',
                      backgroundColor: AppTheme.statLoanedBg,
                      textColor: AppTheme.statLoanedText,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (context) => const ToolsListScreen(initialFilterStatus: ToolStatus.loaned),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatCard(
                      title: 'Ремонт',
                      count: '$inRepairCount',
                      backgroundColor: AppTheme.statRepairBg,
                      textColor: AppTheme.statRepairText,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (context) => const ToolsListScreen(initialFilterStatus: ToolStatus.inRepair),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Швидкі дії
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openAddTool,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Додати'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openHistory,
                      icon: const Icon(Icons.history, size: 18),
                      label: const Text('Історія'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (context) => const StorageLocationsScreen()),
                        );
                      },
                      icon: const Icon(Icons.warehouse, size: 18),
                      label: const Text('Місця'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Секція: Видано зараз
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Видано зараз',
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
                          builder: (context) => const ToolsListScreen(initialFilterStatus: ToolStatus.loaned),
                        ),
                      );
                    },
                    child: const Text('Всі видані'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (loanedTools.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text('Немає активних позик', style: TextStyle(color: Colors.grey)),
                  ),
                )
              else
                ...loanedTools.take(2).map((t) => _buildLoanItem(
                      context,
                      tool: t,
                      title: t.name,
                      borrower: t.loanedTo ?? 'Сусід',
                      term: t.expectedReturnDate ?? 'Не вказано',
                    )),

              const SizedBox(height: 20),

              // Секція: Остання історія
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Остання історія',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF191C1C),
                    ),
                  ),
                  TextButton(
                    onPressed: _openHistory,
                    child: const Text('Вся історія'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildLiveRecentHistory(context, limit: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoanItem(
    BuildContext context, {
    required ToolItem tool,
    required String title,
    required String borrower,
    required String term,
  }) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (context) => ToolDetailScreen(tool: tool)),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.statLoanedBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.outbox_rounded, color: AppTheme.statLoanedText, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text('Позичив: $borrower · До: $term', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveRecentHistory(BuildContext context, {required int limit}) {
    final repo = context.read<ToolsRepository>();
    return StreamBuilder<List<UsageRecord>>(
      stream: repo.watchHistory(),
      builder: (context, snapshot) {
        final records = (snapshot.data ?? const <UsageRecord>[]).take(limit).toList();
        if (records.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text('Історія операцій порожня', style: TextStyle(color: Colors.grey)),
            ),
          );
        }
        String two(int n) => n.toString().padLeft(2, '0');
        return Column(
          children: [
            for (var i = 0; i < records.length; i++) ...[
              if (i > 0) const Divider(height: 16),
              _buildHistoryItem(
                title: records[i].toolName,
                subtitle: '${records[i].action.title}${records[i].details != null ? ' · ${records[i].details}' : ''}',
                dateText: '${two(records[i].timestamp.day)}.${two(records[i].timestamp.month)}.${records[i].timestamp.year}',
                onTap: _openHistory,
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildHistoryItem({
    required String title,
    required String subtitle,
    required String dateText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.history_rounded, color: AppTheme.primaryTeal, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Text(dateText, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
