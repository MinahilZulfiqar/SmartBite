import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formats.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill.dart';
import '../../data/models/menu.dart';
import '../../data/models/menu_draft.dart';
import '../../data/repositories/admin_repository.dart';
import 'draft_dish_form.dart';
import 'widgets/admin_async.dart';
import 'widgets/admin_field.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/draft_photo.dart';
import 'widgets/form_guard.dart';

/// One scanned menu. The admin compares it with the photo and corrects it.
class DraftScreen extends ConsumerWidget {
  const DraftScreen({
    super.key,
    required this.restaurantId,
    required this.draftId,
  });

  final String restaurantId;
  final String draftId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = adminDraftsProvider(restaurantId);
    final drafts = ref.watch(provider);
    final draft = drafts.value
        ?.where((draft) => draft.id == draftId)
        .firstOrNull;
    if (draft != null) {
      return _DraftEditor(restaurantId: restaurantId, draft: draft);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Check draft')),
      body: AdminAsync(
        // Right after a scan, the old list does not have the new draft yet
        value: drafts.isLoading
            ? const AsyncLoading<List<MenuDraft>>()
            : drafts,
        errorTitle: 'Could not load the draft',
        onRetry: () => ref.invalidate(provider),
        builder: (_) => const EmptyState(
          icon: Icons.search_off,
          title: 'This draft is gone',
          message: 'It may be deleted already.',
        ),
      ),
    );
  }
}

class _DraftEditor extends ConsumerStatefulWidget {
  const _DraftEditor({required this.restaurantId, required this.draft});

  final String restaurantId;
  final MenuDraft draft;

  @override
  ConsumerState<_DraftEditor> createState() => _DraftEditorState();
}

class _DraftEditorState extends ConsumerState<_DraftEditor> {
  // What is on the screen. Every change is also saved in the database.
  late List<DraftDish> _dishes = widget.draft.dishes;

  bool _hasUnsaved = false;
  bool _isSaving = false;
  bool _isDeleting = false;

  void _change(DraftDish Function(DraftDish dish) change) {
    setState(() => _dishes = [for (final dish in _dishes) change(dish)]);
    _save();
  }

  /// Saves one request at a time. With quick taps, two requests could arrive in
  /// the wrong order, and the older one would win.
  Future<void> _save() async {
    _hasUnsaved = true;
    if (_isSaving) return; // the loop below also saves this change
    setState(() => _isSaving = true);
    try {
      while (_hasUnsaved) {
        _hasUnsaved = false;
        await ref
            .read(adminRepositoryProvider)
            .saveDraft(widget.draft.id, _dishes);
        if (!mounted) return;
      }
      ref.invalidate(adminDraftsProvider(widget.restaurantId));
    } catch (error) {
      debugPrint('Save draft: $error');
      _hasUnsaved = true; // the page shows "Try again"
      if (mounted) showMessage(context, adminErrorMessage(error));
    }
    if (mounted) setState(() => _isSaving = false);
  }

  Future<void> _correct(DraftDish dish) async {
    // No address of its own, because the form only gives a dish back
    final changed = await Navigator.push<DraftDish>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DraftDishForm(dish: dish, photoPath: widget.draft.photoPath),
      ),
    );
    if (changed == null || !mounted) return;
    _change((old) => old.id == changed.id ? changed : old);
  }

  Future<void> _delete() async {
    final isSure = await confirm(
      context,
      title: 'Delete this draft?',
      message:
          'This deletes the scanned dishes and the menu photo. The menu of the '
          'restaurant does not change. You cannot undo this.',
      action: 'Delete',
      isDanger: true,
    );
    if (!isSure || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(adminRepositoryProvider).deleteDraft(widget.draft);
      if (!mounted) return;
      showMessage(context, 'Draft deleted');
      ref.invalidate(adminDraftsProvider(widget.restaurantId));
      context.pop();
    } catch (error) {
      debugPrint('Delete draft: $error');
      if (!mounted) return;
      setState(() => _isDeleting = false);
      showMessage(context, 'Not deleted. Check your connection and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final included = _dishes.where((dish) => dish.isIncluded);
    final missing = included.where((dish) => !dish.isReady).length;
    final didNotSave = _hasUnsaved && !_isSaving;

    return FormGuard(
      hasChanges: _hasUnsaved,
      isSaving: _isSaving || _isDeleting,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Check draft'),
          actions: [
            IconButton(
              tooltip: 'Delete draft',
              onPressed: _isSaving || _isDeleting ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: _isDeleting,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              DraftPhoto(path: widget.draft.photoPath),
              const SizedBox(height: AppSpacing.md),
              Text(
                '${included.length} of ${_dishes.length} dishes chosen',
                style: text.titleLarge,
              ),
              Text(
                missing == 0
                    ? 'Compare every name and price with the photo. Tap a dish to correct it.'
                    : '$missing still need a course or a price. Tap a dish to correct it.',
              ),
              if (didNotSave) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.cloud_off),
                  label: const Text('Not saved. Try again'),
                ),
              ],
              for (final MapEntry(key: section, value: dishes) in draftSections(
                _dishes,
              ).entries)
                ..._buildSection(section, dishes),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSection(String section, List<DraftDish> dishes) {
    final courses = {for (final dish in dishes) dish.course};
    return [
      const SizedBox(height: AppSpacing.lg),
      Text(
        section.isEmpty ? 'No section' : section,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: AppSpacing.sm),
      ChoiceField<Course?>(
        label: 'Course for all dishes in this section',
        choices: {for (final course in Course.values) course: course.label},
        // Nothing is selected when the dishes have different courses
        selected: courses.length == 1 ? courses.first : null,
        onSelected: (course) => _change(
          (dish) => dish.section == section ? dish.withCourse(course!) : dish,
        ),
      ),
      for (final dish in dishes) ...[
        const SizedBox(height: AppSpacing.sm),
        _DraftDishCard(
          key: ValueKey(dish.id),
          dish: dish,
          onTap: () => _correct(dish),
          onIncluded: (isIncluded) => _change(
            (old) => old.id == dish.id ? old.withIncluded(isIncluded) : old,
          ),
        ),
      ],
    ];
  }
}

/// One dish with a tick. Without the tick it will not go to the menu.
class _DraftDishCard extends StatelessWidget {
  const _DraftDishCard({
    super.key,
    required this.dish,
    required this.onTap,
    required this.onIncluded,
  });

  final DraftDish dish;
  final VoidCallback onTap;
  final ValueChanged<bool> onIncluded;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final price = dish.price;
    final course = dish.course;

    return Card(
      clipBehavior: Clip.antiAlias, // keeps the tap effect inside the corners
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Checkbox(
                value: dish.isIncluded,
                semanticLabel: 'Include ${dish.name}',
                onChanged: (value) => onIncluded(value!),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(dish.name, style: text.titleMedium),
                    if (price != null)
                      Text('${dish.portion.label}: ${formatRupees(price)}'),
                    if (course != null)
                      Text(
                        '${course.label}, for ${peopleText(dish.serves)}',
                        style: text.bodySmall,
                      ),
                    if (dish.description.isNotEmpty)
                      Text(dish.description, style: text.bodySmall),
                    // Only for chosen dishes, the others need no work
                    if (dish.isIncluded && price == null)
                      const _Missing('Price not found'),
                    if (dish.isIncluded && course == null)
                      const _Missing('Choose a course'),
                  ],
                ),
              ),
              const Icon(Icons.edit_outlined, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Pill(
    icon: Icons.error_outline,
    label: label,
    color: AppColors.warning,
    background: AppColors.warningLight,
  );
}
