import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/load_status.dart';
import '../../blocs/tools/tools_cubit.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../core/widgets/tool_card.dart';
import '../../models/tool_item.dart';
import '../home/home_dashboard_screen.dart';
import '../locations/storage_locations_screen.dart';
import '../profile/profile_screen.dart';
import 'tool_detail_screen.dart';
import 'tool_form_screen.dart';

/// Адаптивний екран списку інструментів (S-07 мобільний, S-08 веб/альбомний, FR-09)
/// Повністю інтегрований із ToolsCubit (flutter_bloc) та SharedPreferences (SettingsRepository).
class ToolsListScreen extends StatefulWidget {
  final ToolStatus? initialFilterStatus;

  const ToolsListScreen({super.key, this.initialFilterStatus});

  @override
  State<ToolsListScreen> createState() => _ToolsListScreenState();
}

class _ToolsListScreenState extends State<ToolsListScreen> {
  final _searchController = TextEditingController();
  ToolItem? _selectedTool;

  @override
  void initState() {
    super.initState();
    if (widget.initialFilterStatus != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<ToolsCubit>().setStatusFilter(widget.initialFilterStatus);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onRailSelect(int index) {
    if (index == 1) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const HomeDashboardScreen()),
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

  void _openCreateScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ToolFormScreen()),
    );
  }

  void _openDetailScreen(ToolItem tool) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ToolDetailScreen(tool: tool)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ToolsCubit, ToolsState>(
      listenWhen: (p, c) => c.message != null && p.message != c.message,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message!),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      builder: (context, state) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isWidescreen = constraints.maxWidth >= 850;
            if (isWidescreen) {
              return _buildWidescreenLayout(context, state);
            }
            return _buildMobileLayout(context, state);
          },
        );
      },
    );
  }

  // --- 1. АЛЬБОМНИЙ / ВЕБ МАКЕТ (S-08) ---
  Widget _buildWidescreenLayout(BuildContext context, ToolsState state) {
    final filtered = state.visibleTools;
    if (_selectedTool == null && filtered.isNotEmpty) {
      _selectedTool = filtered.first;
    } else if (_selectedTool != null && !filtered.contains(_selectedTool)) {
      _selectedTool = filtered.isNotEmpty ? filtered.first : null;
    }

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Row(
          children: [
            AppNavigationRail(
              selectedIndex: 1,
              onAddPressed: _openCreateScreen,
              onDestinationSelected: _onRailSelect,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWidescreenHeader(context, state),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _buildToolsGridOrLoading(context, state, filtered, isWidescreen: true),
                          ),
                          const SizedBox(width: 20),
                          if (_selectedTool != null)
                            Expanded(
                              flex: 2,
                              child: _buildWidescreenDetailPanel(context, _selectedTool!),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- 2. МОБІЛЬНИЙ МАКЕТ (S-07) ---
  Widget _buildMobileLayout(BuildContext context, ToolsState state) {
    final filtered = state.visibleTools;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Каталог інструментів', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          _buildSortMenu(context, state),
          IconButton(
            tooltip: 'Додати інструмент',
            icon: const Icon(Icons.add),
            onPressed: _openCreateScreen,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: _onRailSelect,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Дашборд'),
          NavigationDestination(icon: Icon(Icons.handyman_outlined), selectedIcon: Icon(Icons.handyman), label: 'Каталог'),
          NavigationDestination(icon: Icon(Icons.warehouse_outlined), selectedIcon: Icon(Icons.warehouse), label: 'Місця'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Профіль'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateScreen,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: TextField(
                controller: _searchController,
                onChanged: (q) => context.read<ToolsCubit>().setQuery(q),
                decoration: InputDecoration(
                  hintText: 'Пошук за назвою або локацією...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            context.read<ToolsCubit>().setQuery('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            _buildCategoryChips(context, state),
            const Divider(height: 1),
            Expanded(
              child: _buildToolsGridOrLoading(context, state, filtered, isWidescreen: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWidescreenHeader(BuildContext context, ToolsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Каталог інструментів',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF191C1C),
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (q) => context.read<ToolsCubit>().setQuery(q),
                decoration: InputDecoration(
                  hintText: 'Пошук інструментів...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            _buildSortMenu(context, state),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: _openCreateScreen,
              icon: const Icon(Icons.add),
              label: const Text('Додати інструмент'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildCategoryChips(context, state),
      ],
    );
  }

  Widget _buildCategoryChips(BuildContext context, ToolsState state) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: AppConstants.categories.map((cat) {
          final isSelected = state.category == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (_) => context.read<ToolsCubit>().setCategory(cat),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSortMenu(BuildContext context, ToolsState state) {
    return PopupMenuButton<ToolSort>(
      tooltip: 'Сортування',
      icon: const Icon(Icons.sort),
      initialValue: state.sort,
      onSelected: (sort) => context.read<ToolsCubit>().setSort(sort),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: ToolSort.nameAsc,
          child: Text('За назвою (А-Я)'),
        ),
        const PopupMenuItem(
          value: ToolSort.nameDesc,
          child: Text('За назвою (Я-А)'),
        ),
        const PopupMenuItem(
          value: ToolSort.status,
          child: Text('За статусом наявності'),
        ),
      ],
    );
  }

  Widget _buildToolsGridOrLoading(
    BuildContext context,
    ToolsState state,
    List<ToolItem> filtered, {
    required bool isWidescreen,
  }) {
    if (state.status == LoadStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == LoadStatus.failure) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Не вдалося завантажити інструменти'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.read<ToolsCubit>().load(),
              child: const Text('Повторити'),
            ),
          ],
        ),
      );
    }
    if (filtered.isEmpty) {
      return const Center(
        child: Text('Інструментів не знайдено', style: TextStyle(color: Colors.grey)),
      );
    }

    if (isWidescreen) {
      return GridView.builder(
        itemCount: filtered.length,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 360,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 1.5,
        ),
        itemBuilder: (context, i) {
          final tool = filtered[i];
          final isSelected = tool.id == _selectedTool?.id;
          return ToolCard(
            tool: tool,
            isSelected: isSelected,
            onTap: () {
              setState(() => _selectedTool = tool);
            },
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: filtered.length,
      itemBuilder: (context, i) {
        final tool = filtered[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ToolCard(
            tool: tool,
            onTap: () => _openDetailScreen(tool),
          ),
        );
      },
    );
  }

  Widget _buildWidescreenDetailPanel(BuildContext context, ToolItem tool) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tool.name,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Редагувати',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => ToolFormScreen(tool: tool)),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Видалити',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () async {
                    final cubit = context.read<ToolsCubit>();
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Видалити інструмент?'),
                        content: Text('«${tool.name}» буде видалено з бази.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Видалити')),
                        ],
                      ),
                    );
                    if (ok == true && mounted) {
                      await cubit.deleteTool(tool);
                    }
                  },
                ),
              ],
            ),
            const Divider(height: 24),
            Text('Категорія: ${tool.category}', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 6),
            Text('Локація: ${tool.location}', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 6),
            Text('Стан: ${tool.condition}', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 6),
            Text('Статус: ${tool.statusTitle}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text(tool.description, style: TextStyle(color: Colors.grey.shade700)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _openDetailScreen(tool),
                child: const Text('Повні деталі інструмента'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
