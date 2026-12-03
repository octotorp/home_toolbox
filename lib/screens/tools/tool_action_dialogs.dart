import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tools/tools_cubit.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_text_field.dart';
import '../../models/tool_item.dart';

/// Модальні вікна та форми для операцій через [ToolsCubit] (Cloud Firestore):
/// Видати, Повернути (зі станом після використання), Редагувати, Змінити стан, Видалити.
class ToolActionDialogs {
  /// 1. Діалог видачі інструмента або повернення позиченого (FR-10)
  static Future<ToolItem?> showLoanDialog(
    BuildContext context,
    ToolItem tool,
  ) async {
    final cubit = context.read<ToolsCubit>();
    final messenger = ScaffoldMessenger.of(context);

    if (tool.status == ToolStatus.loaned) {
      String conditionAfter = tool.condition.contains('Ремонт')
          ? 'Добрий'
          : tool.condition;
      const conditions = ['Відмінний', 'Добрий', 'Потребує ремонту'];

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.assignment_return_outlined,
                    color: AppTheme.primaryTeal),
                SizedBox(width: 10),
                Text(
                  'Повернення інструмента',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Інструмент "${tool.name}" зараз перебуває у позиці: ${tool.loanedTo ?? "позичальника"}.\nЗафіксувати повернення на місце (${tool.location})?',
                    style: const TextStyle(fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Стан після повернення:',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  RadioGroup<String>(
                    groupValue: conditionAfter,
                    onChanged: (val) {
                      if (val != null) setState(() => conditionAfter = val);
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: conditions
                          .map((c) => RadioListTile<String>(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(c),
                                value: c,
                                activeColor: AppTheme.primaryTeal,
                              ))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
            actionsPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Скасувати',
                    style: TextStyle(color: Color(0xFF52605E))),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryTeal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Підтвердити повернення'),
              ),
            ],
          ),
        ),
      );

      if (confirmed == true) {
        await cubit.returnTool(tool, conditionAfter: conditionAfter);
        final updated = cubit.state.tools.firstWhere(
          (t) => t.id == tool.id,
          orElse: () => tool.copyWith(
            condition: conditionAfter,
            status: conditionAfter.toLowerCase().contains('ремонт')
                ? ToolStatus.inRepair
                : ToolStatus.available,
            clearLoan: true,
          ),
        );
        messenger.showSnackBar(
          SnackBar(
            content:
                Text('Інструмент "${tool.name}" успішно повернено до комори!'),
            backgroundColor: AppTheme.primaryTeal,
          ),
        );
        return updated;
      }
      return null;
    }

    final personController = TextEditingController(text: 'Сусід Андрій');
    final daysController = TextEditingController(text: '7');
    final notesController = TextEditingController();

    final payload = await showDialog<({String person, String days, String note})?>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.swap_horiz_rounded, color: AppTheme.primaryTeal),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Видати: ${tool.name}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Вкажіть дані позичальника та термін позики:',
                  style: TextStyle(color: Color(0xFF52605E), fontSize: 14),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: personController,
                  label: 'Кому видано (імʼя позичальника)',
                  hint: 'Наприклад: Сусід Андрій, Брат Олег',
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: daysController,
                  label: 'Термін позики (днів)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: notesController,
                  label: 'Телефон або примітка (необовʼязково)',
                  hint: '+380 ...',
                ),
              ],
            ),
          ),
        ),
        actionsPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Скасувати',
                style: TextStyle(color: Color(0xFF52605E))),
          ),
          ElevatedButton(
            onPressed: () {
              final person = personController.text.trim().isEmpty
                  ? 'Сусід'
                  : personController.text.trim();
              final days = daysController.text.trim().isEmpty
                  ? '7'
                  : daysController.text.trim();
              Navigator.of(ctx).pop((
                person: person,
                days: days,
                note: notesController.text.trim(),
              ));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryTeal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Видати інструмент'),
          ),
        ],
      ),
    );

    if (payload != null) {
      await cubit.loanTool(tool, payload.person, payload.days, payload.note);
      final updated = cubit.state.tools.firstWhere(
        (t) => t.id == tool.id,
        orElse: () => tool.copyWith(
          status: ToolStatus.loaned,
          loanedTo: payload.person,
          loanedDate: 'сьогодні',
          expectedReturnDate: '${payload.days} днів',
        ),
      );
      messenger.showSnackBar(
        SnackBar(
          content:
              Text('Інструмент "${updated.name}" видано: ${updated.loanedTo}!'),
          backgroundColor: AppTheme.primaryTeal,
        ),
      );
      return updated;
    }
    return null;
  }

  /// 2. Діалог редагування параметрів інструмента
  static Future<ToolItem?> showEditToolDialog(
    BuildContext context,
    ToolItem tool,
  ) async {
    final cubit = context.read<ToolsCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final nameController = TextEditingController(text: tool.name);
    final locationController = TextEditingController(text: tool.location);
    final notesController = TextEditingController(text: tool.notes ?? '');
    String selectedCategory = tool.category;
    String selectedCondition = tool.condition;

    final categories = ['Електроінструмент', 'Електро', 'Ручні', 'Інше'];
    if (!categories.contains(selectedCategory)) {
      categories.insert(0, selectedCategory);
    }

    final conditions = ['Відмінний', 'Добрий стан', 'Добрий', 'Ремонт'];
    if (!conditions.contains(selectedCondition)) {
      conditions.insert(0, selectedCondition);
    }

    final result = await showDialog<ToolItem?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.edit_outlined, color: AppTheme.primaryTeal),
              SizedBox(width: 10),
              Text('Редагувати інструмент',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: nameController,
                    label: 'Назва інструмента',
                  ),
                  const SizedBox(height: 14),
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Категорія',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCategory,
                        isExpanded: true,
                        items: categories
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => selectedCategory = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: locationController,
                    label: 'Місце зберігання',
                  ),
                  const SizedBox(height: 14),
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Технічний стан',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCondition,
                        isExpanded: true,
                        items: conditions
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => selectedCondition = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: notesController,
                    label: 'Нотатки / примітки',
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actionsPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Скасувати',
                  style: TextStyle(color: Color(0xFF52605E))),
            ),
            ElevatedButton(
              onPressed: () {
                final newName = nameController.text.trim().isEmpty
                    ? tool.name
                    : nameController.text.trim();
                final newLocation = locationController.text.trim().isEmpty
                    ? tool.location
                    : locationController.text.trim();
                final isRepair =
                    selectedCondition.toLowerCase().contains('ремонт');

                final updated = tool.copyWith(
                  name: newName,
                  category: selectedCategory,
                  location: newLocation,
                  condition: selectedCondition,
                  status: isRepair
                      ? ToolStatus.inRepair
                      : (tool.status == ToolStatus.inRepair
                          ? ToolStatus.available
                          : tool.status),
                  notes: notesController.text.trim(),
                );
                Navigator.of(ctx).pop(updated);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Зберегти зміни'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      await cubit.updateTool(result);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Дані інструмента "${result.name}" оновлено у Firestore!'),
          backgroundColor: AppTheme.primaryTeal,
        ),
      );
    }
    return result;
  }

  /// 3. Діалог швидкої зміни стану
  static Future<ToolItem?> showChangeConditionDialog(
    BuildContext context,
    ToolItem tool,
  ) async {
    final cubit = context.read<ToolsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final conditions = ['Відмінний', 'Добрий стан', 'Потребує ремонту'];
    String chosen = conditions.contains(tool.condition)
        ? tool.condition
        : conditions.first;

    final chosenCondition = await showDialog<String?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Змінити стан інструмента',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          content: RadioGroup<String>(
            groupValue: chosen,
            onChanged: (val) {
              if (val != null) setState(() => chosen = val);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: conditions
                  .map((cond) => RadioListTile<String>(
                        title: Text(cond),
                        value: cond,
                        activeColor: AppTheme.primaryTeal,
                      ))
                  .toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Скасувати',
                  style: TextStyle(color: Color(0xFF52605E))),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(chosen),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                foregroundColor: Colors.white,
              ),
              child: const Text('Застосувати'),
            ),
          ],
        ),
      ),
    );

    if (chosenCondition != null) {
      await cubit.changeCondition(tool, chosenCondition);
      final updated = cubit.state.tools.firstWhere(
        (t) => t.id == tool.id,
        orElse: () => tool.copyWith(condition: chosenCondition),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text('Стан оновлено: ${updated.condition}'),
          backgroundColor: AppTheme.primaryTeal,
        ),
      );
      return updated;
    }
    return null;
  }

  /// 4. Діалог видалення інструмента (FR-08)
  static Future<bool> showDeleteDialog(
    BuildContext context,
    ToolItem tool,
  ) async {
    final cubit = context.read<ToolsCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: Color(0xFFA82222)),
            SizedBox(width: 10),
            Text('Видалити інструмент?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Ви дійсно бажаєте безповоротно видалити "${tool.name}" разом із його історією та фото?',
          style: const TextStyle(fontSize: 15),
        ),
        actionsPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Скасувати',
                style: TextStyle(color: Color(0xFF52605E))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFA82222),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await cubit.deleteTool(tool);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Інструмент "${tool.name}" видалено з Firestore.'),
          backgroundColor: const Color(0xFFA82222),
        ),
      );
      return true;
    }
    return false;
  }
}
