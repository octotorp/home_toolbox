import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../blocs/locations/locations_cubit.dart';
import '../../blocs/tools/tool_form_bloc.dart';
import '../../blocs/tools/tools_cubit.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_navigation_rail.dart';
import '../../core/widgets/remote_image_box.dart';
import '../../models/tool_item.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/media_storage_repository.dart';
import '../../repositories/tools_repository.dart';
import '../home/home_dashboard_screen.dart';
import '../locations/storage_locations_screen.dart';
import '../profile/profile_screen.dart';
import 'tools_list_screen.dart';

/// Екран створення (tool == null) та редагування інструмента (S-08, FR-07).
/// Керується менеджером стану [ToolFormBloc] (завдання 7 ЛР №6) та підтримує
/// вибір і завантаження фото інструмента у хмарне сховище (завдання 8 і 9).
class ToolFormScreen extends StatelessWidget {
  final ToolItem? tool;
  const ToolFormScreen({super.key, this.tool});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => ToolFormBloc(
        toolsRepository: ctx.read<ToolsRepository>(),
        mediaStorage: ctx.read<MediaStorageRepository>(),
        authRepository: ctx.read<AuthRepository>(),
        initialPhotoUrl: tool?.photoUrl,
      ),
      child: _ToolFormView(tool: tool),
    );
  }
}

class _ToolFormView extends StatefulWidget {
  final ToolItem? tool;
  const _ToolFormView({this.tool});

  @override
  State<_ToolFormView> createState() => _ToolFormViewState();
}

class _ToolFormViewState extends State<_ToolFormView> {
  static const _categories = ['Електроінструмент', 'Ручні', 'Інше'];
  static const _conditions = ['Відмінний', 'Добрий', 'Задовільний', 'Ремонт'];

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _name;
  late final TextEditingController _serial;
  late final TextEditingController _date;
  late final TextEditingController _description;
  late final TextEditingController _notes;
  late String _category;
  late String _location;
  late String _condition;

  bool get _isEdit => widget.tool != null;

  @override
  void initState() {
    super.initState();
    final t = widget.tool;
    _name = TextEditingController(text: t?.name ?? '');
    _serial = TextEditingController(text: t?.serialNumber ?? '');
    _date = TextEditingController(text: t?.purchaseDate ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _notes = TextEditingController(text: t?.notes ?? '');
    _category = t?.category ?? _categories.first;
    _location = t?.location ?? AppConstants.storageLocations.first;
    _condition = t?.condition ?? _conditions[1];
  }

  @override
  void dispose() {
    for (final c in [_name, _serial, _date, _description, _notes]) {
      c.dispose();
    }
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
        MaterialPageRoute<void>(
            builder: (_) => const StorageLocationsScreen()),
      );
    } else if (index == 3) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
      );
    }
  }

  // ---------- валідатори ----------
  String? _validateName(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Введіть назву інструмента';
    if (s.length < 2) return 'Назва має містити щонайменше 2 символи';
    if (s.length > 60) return 'Назва не може перевищувати 60 символів';
    return null;
  }

  String? _validateSerial(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    if (!RegExp(r'^[A-Za-z0-9\-]{3,24}$').hasMatch(s)) {
      return 'Лише латиниця, цифри та дефіс (3–24 символи)';
    }
    return null;
  }

  String? _validateDate(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    final m = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$').firstMatch(s);
    if (m == null) return 'Формат дати: дд.мм.рррр';
    final d = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final y = int.parse(m.group(3)!);
    final parsed = DateTime(y, mo, d);
    if (parsed.day != d || parsed.month != mo) return 'Такої дати не існує';
    if (parsed.isAfter(DateTime.now())) {
      return 'Дата покупки не може бути в майбутньому';
    }
    return null;
  }

  String? _validateDescription(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Додайте короткий опис';
    if (s.length > 300) return 'Опис не може перевищувати 300 символів';
    return null;
  }

  String? _nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

  Future<void> _pickPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Файл перевищує ліміт 5 МБ (вимога ЛР №2).'),
            backgroundColor: Color(0xFFBA1A1A),
          ),
        );
        return;
      }
      if (!mounted) return;
      context.read<ToolFormBloc>().add(ToolFormPhotoSelected(
            bytes: bytes,
            fileName: picked.name,
            mimeType: picked.mimeType,
          ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не вдалося обрати зображення: $e'),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ToolFormBloc>().add(ToolFormSubmitted(
          existingTool: widget.tool,
          name: _name.text,
          category: _category,
          location: _location,
          condition: _condition,
          description: _description.text,
          serialNumber: _nullIfEmpty(_serial.text),
          purchaseDate: _nullIfEmpty(_date.text),
          notes: _nullIfEmpty(_notes.text),
        ));
  }

  List<String> _withCurrent(Iterable<String> base, String current) =>
      {...base, current}.toList();

  @override
  Widget build(BuildContext context) {
    final locationTitles = context
        .watch<LocationsCubit>()
        .state
        .locations
        .map((l) => l.title);
    final locations = _withCurrent(
      {...AppConstants.storageLocations, ...locationTitles},
      _location,
    );

    return BlocConsumer<ToolFormBloc, ToolFormState>(
      listener: (context, state) {
        if (state is ToolFormSuccess) {
          context.read<ToolsCubit>().refresh();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.isEdit
                    ? 'Інструмент «${state.savedTool.name}» оновлено у Firestore!'
                    : 'Інструмент «${state.savedTool.name}» збережено у Firestore!',
              ),
              backgroundColor: const Color(0xFF2E7D32),
            ),
          );
          Navigator.of(context).pop(state.savedTool);
        } else if (state is ToolFormError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xFFBA1A1A),
            ),
          );
        }
      },
      builder: (context, formState) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isWidescreen = constraints.maxWidth >= 900;
            if (isWidescreen) {
              return _buildWidescreenLayout(context, locations, formState);
            }
            return _buildMobileLayout(context, locations, formState);
          },
        );
      },
    );
  }

  // ================= 1. ДЕСКТОПНИЙ МАКЕТ =================
  Widget _buildWidescreenLayout(
    BuildContext context,
    List<String> locations,
    ToolFormState formState,
  ) {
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
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Назад до каталогу'),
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
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.primaryTeal.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                _isEdit
                                    ? Icons.edit_note_rounded
                                    : Icons.add_circle_outline_rounded,
                                color: AppTheme.primaryTeal,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isEdit
                                        ? 'Редагування інструмента'
                                        : 'Додати новий інструмент',
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF191C1C),
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Синхронізація з Cloud Firestore та хмарним сховищем фото',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: const Color(0xFFE2EBE9), width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Form(
                            key: _formKey,
                            child: _buildFormFields(
                              locations,
                              formState,
                              isWidescreen: true,
                            ),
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
  Widget _buildMobileLayout(
    BuildContext context,
    List<String> locations,
    ToolFormState formState,
  ) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Редагування інструмента' : 'Новий інструмент',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
            child: _buildFormFields(
              locations,
              formState,
              isWidescreen: false,
            ),
          ),
        ),
      ),
    );
  }

  // ================= ПОЛЯ ФОРМИ =================
  Widget _buildFormFields(
    List<String> locations,
    ToolFormState formState, {
    required bool isWidescreen,
  }) {
    final isBusy = formState is ToolFormUploadingPhoto ||
        formState is ToolFormSubmitting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader('Фотографія інструмента'),
        const SizedBox(height: 12),
        _buildPhotoPickerSection(formState, isBusy: isBusy),
        const SizedBox(height: 24),

        _buildSectionHeader('Основна інформація'),
        const SizedBox(height: 12),
        TextFormField(
          controller: _name,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Назва інструмента *',
            hintText: 'наприклад: Дриль ударний Bosch GSB 13 RE',
            prefixIcon: Icon(Icons.handyman_outlined),
            border: OutlineInputBorder(),
          ),
          validator: _validateName,
        ),
        const SizedBox(height: 16),

        if (isWidescreen)
          Row(
            children: [
              Expanded(child: _buildCategoryDropdown()),
              const SizedBox(width: 16),
              Expanded(child: _buildConditionDropdown()),
            ],
          )
        else ...[
          _buildCategoryDropdown(),
          const SizedBox(height: 16),
          _buildConditionDropdown(),
        ],
        const SizedBox(height: 24),

        _buildSectionHeader('Місце та облік'),
        const SizedBox(height: 12),
        _buildLocationDropdown(locations),
        const SizedBox(height: 16),

        if (isWidescreen)
          Row(
            children: [
              Expanded(child: _buildSerialField()),
              const SizedBox(width: 16),
              Expanded(child: _buildDateField()),
            ],
          )
        else ...[
          _buildSerialField(),
          const SizedBox(height: 16),
          _buildDateField(),
        ],
        const SizedBox(height: 24),

        _buildSectionHeader('Опис та примітки'),
        const SizedBox(height: 12),
        TextFormField(
          controller: _description,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Опис інструмента *',
            hintText: 'Потужність, особливості, комплектація...',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
          validator: _validateDescription,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _notes,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Додаткові нотатки (опціонально)',
            hintText: 'Зберігати у кейсі, запасні свердла тощо',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 28),

        if (formState is ToolFormUploadingPhoto)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Text('Завантаження фото "${formState.fileName}" у хмарне сховище...'),
              ],
            ),
          )
        else if (formState is ToolFormSubmitting)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Text('Збереження запису у Cloud Firestore...'),
              ],
            ),
          ),

        // Кнопки дій
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: isBusy ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Скасувати'),
            ),
            const SizedBox(width: 14),
            FilledButton.icon(
              onPressed: isBusy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_isEdit ? 'Зберегти зміни' : 'Додати до комори'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPhotoPickerSection(
    ToolFormState formState, {
    required bool isBusy,
  }) {
    final pickedBytes = formState is ToolFormEditing
        ? formState.pickedBytes
        : (formState is ToolFormError ? formState.pickedBytes : null);
    final pickedName = formState is ToolFormEditing
        ? formState.pickedFileName
        : (formState is ToolFormError ? formState.pickedFileName : null);
    final remoteUrl = formState is ToolFormEditing
        ? formState.remotePhotoUrl
        : (formState is ToolFormError ? formState.remotePhotoUrl : null);

    final hasPhoto =
        pickedBytes != null || (remoteUrl != null && remoteUrl.isNotEmpty);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4FBFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD5E6E3)),
      ),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: const Color(0xFFCCDEDA),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: RemoteImageBox(
              memoryBytes: pickedBytes,
              imageUrl: remoteUrl,
              width: 84,
              height: 84,
              fallback: const Icon(
                Icons.add_a_photo_outlined,
                color: AppTheme.primaryTeal,
                size: 32,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pickedName != null
                      ? 'Обрано файл: $pickedName'
                      : (hasPhoto
                          ? 'Фото прикріплено (зберігається у хмарі)'
                          : 'Додайте фото інструмента (JPEG/PNG до 5 МБ)'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF191C1C),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: isBusy ? null : _pickPhoto,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(hasPhoto ? 'Змінити фото' : 'Обрати файл'),
                    ),
                    if (hasPhoto)
                      TextButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => context
                                .read<ToolFormBloc>()
                                .add(const ToolFormPhotoCleared()),
                        icon: const Icon(Icons.delete_outline,
                            size: 18, color: Color(0xFFBA1A1A)),
                        label: const Text(
                          'Прибрати',
                          style: TextStyle(color: Color(0xFFBA1A1A)),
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

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF191C1C),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Divider(color: Color(0xFFE2EBE9), thickness: 1)),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _category,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Категорія',
        prefixIcon: Icon(Icons.category_outlined),
        border: OutlineInputBorder(),
      ),
      items: _withCurrent(_categories, _category)
          .map((c) => DropdownMenuItem(
                value: c,
                child: Text(c, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) => setState(() => _category = v ?? _category),
    );
  }

  Widget _buildConditionDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _condition,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Технічний стан',
        prefixIcon: Icon(Icons.health_and_safety_outlined),
        border: OutlineInputBorder(),
      ),
      items: _withCurrent(_conditions, _condition)
          .map((c) => DropdownMenuItem(
                value: c,
                child: Text(c, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) => setState(() => _condition = v ?? _condition),
    );
  }

  Widget _buildLocationDropdown(List<String> locations) {
    return DropdownButtonFormField<String>(
      initialValue: _location,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Місце зберігання',
        prefixIcon: Icon(Icons.warehouse_outlined),
        border: OutlineInputBorder(),
      ),
      items: locations
          .map((c) => DropdownMenuItem(
                value: c,
                child: Text(c, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) => setState(() => _location = v ?? _location),
    );
  }

  Widget _buildSerialField() {
    return TextFormField(
      controller: _serial,
      decoration: const InputDecoration(
        labelText: 'Серійний номер (опціонально)',
        hintText: 'наприклад: SN-8849201',
        prefixIcon: Icon(Icons.qr_code_2_rounded),
        border: OutlineInputBorder(),
      ),
      validator: _validateSerial,
    );
  }

  Widget _buildDateField() {
    return TextFormField(
      controller: _date,
      keyboardType: TextInputType.datetime,
      decoration: const InputDecoration(
        labelText: 'Дата покупки (опціонально)',
        hintText: 'дд.мм.рррр',
        prefixIcon: Icon(Icons.calendar_today_outlined),
        border: OutlineInputBorder(),
      ),
      validator: _validateDate,
    );
  }
}
