import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/locations/locations_cubit.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../models/storage_location.dart';
import '../home/home_dashboard_screen.dart';
import '../profile/profile_screen.dart';
import '../tools/tools_list_screen.dart';
import 'storage_locations_screen.dart';

/// Створення (location == null) та редагування місця зберігання.
/// Адаптивний інтерфейс (Widescreen + Mobile) з валідацією та інтеграцією з LocationsCubit.
class LocationFormScreen extends StatefulWidget {
  final StorageLocation? location;
  const LocationFormScreen({super.key, this.location});

  @override
  State<LocationFormScreen> createState() => _LocationFormScreenState();
}

class _LocationFormScreenState extends State<LocationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _subtitle;

  bool get _isEdit => widget.location != null;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.location?.title ?? '');
    _subtitle = TextEditingController(text: widget.location?.subtitle ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    super.dispose();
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

  String? _validateTitle(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Введіть назву місця';
    if (s.length > 30) return 'Назва не може перевищувати 30 символів';
    final exists = context.read<LocationsCubit>().state.locations.any(
          (l) => l.id != widget.location?.id && l.title.toLowerCase() == s.toLowerCase(),
        );
    return exists ? 'Місце з такою назвою вже існує' : null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final cubit = context.read<LocationsCubit>();
    final nav = Navigator.of(context);
    final base = widget.location;
    final item = base?.copyWith(title: _title.text.trim(), subtitle: _subtitle.text.trim()) ??
        StorageLocation(
          id: 'loc_${DateTime.now().microsecondsSinceEpoch}',
          title: _title.text.trim(),
          subtitle: _subtitle.text.trim(),
        );
    await cubit.save(item, isNew: !_isEdit);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Місце зберігання оновлено!' : 'Нове місце додано!'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    }

    nav.pop(item);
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
              selectedIndex: 2,
              onDestinationSelected: _onRailSelect,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryTeal.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                _isEdit ? Icons.edit_location_alt_rounded : Icons.add_location_alt_rounded,
                                color: AppTheme.primaryTeal,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isEdit ? 'Редагування місця' : 'Нове місце зберігання',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF191C1C),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Організація зон домашньої майстерні, гаража або комори',
                                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.all(28),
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
                          child: Form(
                            key: _formKey,
                            child: _buildFormFields(),
                          ),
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
  Widget _buildMobileLayout(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Редагування місця' : 'Нове місце',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2EBE9)),
          ),
          child: Form(
            key: _formKey,
            child: _buildFormFields(),
          ),
        ),
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _title,
          decoration: const InputDecoration(
            labelText: 'Назва місця *',
            hintText: 'наприклад: Гараж або Комора',
            prefixIcon: Icon(Icons.warehouse_outlined),
            border: OutlineInputBorder(),
          ),
          validator: _validateTitle,
        ),
        const SizedBox(height: 18),
        TextFormField(
          controller: _subtitle,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Опис (полиці, ящики, шафи)',
            hintText: 'наприклад: Стелаж А, стелаж Б, верстак',
            prefixIcon: Icon(Icons.notes_rounded),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Скасувати'),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.check_rounded),
              label: Text(_isEdit ? 'Зберегти зміни' : 'Створити місце'),
            ),
          ],
        ),
      ],
    );
  }
}
