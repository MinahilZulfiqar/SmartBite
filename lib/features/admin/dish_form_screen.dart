import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formats.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/people_stepper.dart';
import '../../data/models/admin_menu.dart';
import '../../data/models/menu.dart';
import '../../data/repositories/admin_repository.dart';
import 'form_checks.dart';
import 'widgets/admin_async.dart';
import 'widgets/admin_field.dart';
import 'widgets/form_guard.dart';
import 'widgets/photo_field.dart';

/// Adds a dish, or edits one when there is a [dishId].
class DishFormScreen extends ConsumerWidget {
  const DishFormScreen({super.key, required this.restaurantId, this.dishId});

  final String restaurantId;
  final String? dishId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = adminMenuProvider(restaurantId);
    final menu = ref.watch(provider);
    final dish = menu.value?.dishes
        .where((dish) => dish.items.any((item) => item.id == dishId))
        .firstOrNull;

    if (menu.value case final loaded? when dishId == null || dish != null) {
      return _DishForm(restaurantId: restaurantId, menu: loaded, dish: dish);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit dish')),
      body: AdminAsync(
        value: menu,
        errorTitle: 'Could not load the menu',
        onRetry: () => ref.invalidate(provider),
        builder: (_) => const EmptyState(
          icon: Icons.search_off,
          title: 'This dish is gone',
          message: 'It may be deleted already.',
        ),
      ),
    );
  }
}

class _DishForm extends ConsumerStatefulWidget {
  const _DishForm({
    required this.restaurantId,
    required this.menu,
    required this.dish,
  });

  final String restaurantId;
  final AdminMenu menu;
  final AdminDish? dish; // null = a new one

  @override
  ConsumerState<_DishForm> createState() => _DishFormState();
}

class _DishFormState extends ConsumerState<_DishForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameFocus = FocusNode();

  // The dish as it was when the form opened
  late final _old = widget.dish;
  late final Map<Portion, MenuItem> _oldItems = {
    for (final item in _old?.items ?? <MenuItem>[]) item.portion: item,
  };

  late final _name = TextEditingController(text: _old?.name);
  late final _section = TextEditingController(text: _old?.section);
  late final _description = TextEditingController(text: _old?.description);
  late final Map<Portion, TextEditingController> _prices = {
    for (final portion in Portion.values)
      portion: TextEditingController(
        text: _oldItems[portion]?.price.toString(),
      ),
  };
  late final Set<Portion> _portions = _oldItems.isEmpty
      ? {Portion.full}
      : _oldItems.keys.toSet();

  late Course? _course = _old?.course;
  // Half and full usually feed a different number of people
  late final Map<Portion, int> _serves = {
    for (final portion in Portion.values)
      portion: _oldItems[portion]?.serves ?? 1,
  };

  // The id of each portion. We make the ids here and not in the database, so
  // trying again after bad internet never adds the same dish twice.
  late final Map<Portion, String> _ids = {
    for (final MapEntry(:key, :value) in _oldItems.entries) key: value.id,
  };

  late bool _isAvailable = _old?.isAvailable ?? true;
  late String? _photoUrl = _old?.imageUrl;
  PhotoFile? _newPhoto;

  bool _hasChanges = false;
  bool _isSaving = false;

  @override
  void dispose() {
    for (final field in [_name, _section, _description, ..._prices.values]) {
      field.dispose();
    }
    _nameFocus.dispose();
    super.dispose();
  }

  /// Runs [change] and remembers that there is something to save.
  void _change(VoidCallback change) => setState(() {
    change();
    _hasChanges = true;
  });

  String? _checkDishName(String? value) {
    final name = value?.trim().toLowerCase() ?? '';
    if (name.isEmpty) return 'Please enter the name';
    if (name.length > 150) return 'Please use at most 150 letters';
    final section = _section.text.trim().toLowerCase();
    final isDouble = widget.menu.dishes.any(
      (dish) =>
          !dish.items.any((item) => _ids.containsValue(item.id)) &&
          dish.name.toLowerCase() == name &&
          (dish.section ?? '').toLowerCase() == section,
    );
    return isDouble
        ? 'This dish is already in this section. Open it in the menu to edit it.'
        : null;
  }

  Future<void> _save({bool addAnother = false}) async {
    if (!checkForm(_formKey)) return;
    FocusScope.of(context).unfocus(); // hides the keyboard
    setState(() => _isSaving = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .saveDish(
            widget.restaurantId,
            DishChanges(
              menuId: _old?.menuId ?? widget.menu.menuId,
              items: _items(),
              removedItemIds: [
                for (final item in _oldItems.values)
                  if (!_portions.contains(item.portion)) item.id,
              ],
              newPhoto: _newPhoto,
              oldPhotoUrl: _old?.imageUrl,
            ),
          );
      if (!mounted) return;
      reloadRestaurants(ref, id: widget.restaurantId);
      showMessage(context, '${_name.text.trim()} saved');
      addAnother ? _startNextDish() : context.pop();
    } catch (error) {
      debugPrint('Save dish: $error');
      if (!mounted) return;
      setState(() => _isSaving = false);
      showMessage(context, adminErrorMessage(error));
    }
  }

  /// One row for each portion.
  List<MenuItem> _items() {
    final description = _description.text.trim();
    return [
      for (final portion in Portion.values)
        if (_portions.contains(portion))
          _item(portion, description.isEmpty ? null : description),
    ];
  }

  MenuItem _item(Portion portion, String? description) {
    final old = _oldItems[portion];
    final price = parsePrice(_prices[portion]!.text)!; // checked before
    // Half can be sold out while full is not. Keep that when the switch was
    // not touched.
    final isAvailable = old != null && _isAvailable == _old!.isAvailable
        ? old.isAvailable
        : _isAvailable;
    return MenuItem(
      id: _ids.putIfAbsent(portion, () => const Uuid().v4()),
      name: _name.text.trim(),
      description: description,
      section: _sectionName(),
      course: _course,
      serves: portion == Portion.serves2 ? 2 : _serves[portion]!,
      portion: portion,
      price: price,
      // A new or changed price is Unverified until the next menu check
      priceVerifiedAt: price == old?.price ? old?.priceVerifiedAt : null,
      imageUrl: _photoUrl,
      isAvailable: isAvailable,
    );
  }

  /// Uses the spelling of a section that exists, so "bbq" joins "BBQ".
  String? _sectionName() {
    final typed = _section.text.trim();
    if (typed.isEmpty) return null;
    return widget.menu.sections.firstWhere(
      (section) => section.toLowerCase() == typed.toLowerCase(),
      orElse: () => typed,
    );
  }

  /// Keeps the section, the course and the portions, because the next dish on a
  /// printed menu usually has the same ones.
  void _startNextDish() {
    for (final field in [_name, _description, ..._prices.values]) {
      field.clear();
    }
    setState(() {
      _ids.clear(); // the next dish needs new ids
      _serves.updateAll((portion, people) => 1);
      _isAvailable = true;
      _newPhoto = null;
      _isSaving = false;
      _hasChanges = false;
    });
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = _old == null;

    return FormGuard(
      hasChanges: _hasChanges,
      isSaving: _isSaving,
      child: Scaffold(
        appBar: AppBar(title: Text(isNew ? 'Add dish' : 'Edit dish')),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              if (isNew)
                OutlinedButton(
                  onPressed: _isSaving ? null : () => _save(addAnother: true),
                  child: const Text('Save and add another'),
                ),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(
                  _isSaving
                      ? 'Saving…'
                      : isNew
                      ? 'Save dish'
                      : 'Save changes',
                ),
              ),
            ],
          ),
        ),
        // Nothing can be changed while it is saving
        body: AbsorbPointer(
          absorbing: _isSaving,
          child: Form(
            key: _formKey,
            onChanged: () {
              if (!_hasChanges) setState(() => _hasChanges = true);
            },
            // Not a ListView: that forgets fields outside the screen, and then
            // they would not be checked
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: _fields(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields() {
    final text = Theme.of(context).textTheme;
    final removed = [
      for (final portion in _oldItems.keys)
        if (!_portions.contains(portion)) portion.label,
    ];

    return [
      AdminField(
        label: 'Section (optional)',
        hint: 'For example BBQ or Drinks',
        controller: _section,
      ),
      if (widget.menu.sections.isNotEmpty)
        // Tap a section instead of typing it
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final section in widget.menu.sections)
              ActionChip(
                label: Text(section),
                onPressed: () => _section.text = section,
              ),
          ],
        ),
      AdminField(
        label: 'Dish name',
        hint: 'For example Chicken Karahi',
        controller: _name,
        focusNode: _nameFocus,
        validator: _checkDishName,
      ),
      FormField<Course>(
        initialValue: _course,
        validator: (_) => _course == null ? 'Please choose the course' : null,
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            ChoiceField<Course?>(
              label: 'Course',
              choices: {
                for (final course in Course.values) course: course.label,
              },
              selected: _course,
              onSelected: (course) {
                _course = course;
                field.didChange(course);
              },
            ),
            // The form checks again only on save, so hide the message ourselves
            if (field.errorText case final message? when _course == null)
              Text(
                message,
                style: text.bodySmall?.copyWith(color: AppColors.danger),
              ),
          ],
        ),
      ),
      FieldLabel(
        label: 'Portions',
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final portion in Portion.values)
              FilterChip(
                label: Text(portion.label),
                selected: _portions.contains(portion),
                onSelected: (isSelected) {
                  // A dish always needs at least one portion
                  if (!isSelected && _portions.length == 1) return;
                  _change(
                    () => isSelected
                        ? _portions.add(portion)
                        : _portions.remove(portion),
                  );
                },
              ),
          ],
        ),
      ),
      if (removed.isNotEmpty)
        Text(
          '${removed.join(' and ')} will be deleted when you save.',
          style: text.bodyMedium?.copyWith(color: AppColors.danger),
        ),
      for (final portion in Portion.values)
        if (_portions.contains(portion)) ...[
          AdminField(
            key: ValueKey(portion),
            label: 'Price for ${portion.label} (Rs.)',
            hint: 'For example 1250',
            controller: _prices[portion]!,
            validator: checkPrice,
            keyboardType: TextInputType.number,
          ),
          // "Serves 2" already says it
          if (portion != Portion.serves2)
            PeopleStepper(
              label: 'People served by ${portion.label}',
              forWhat: ' for ${portion.label}',
              people: _serves[portion]!,
              onChanged: (people) => _change(() => _serves[portion] = people),
            ),
        ],
      Text(
        'A new or changed price is not verified until you tap "Prices checked '
        'today" on the menu page.',
        style: text.bodySmall,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text('Available', style: text.titleMedium),
        subtitle: Text(
          'When it is off, people do not see this dish.',
          style: text.bodySmall,
        ),
        value: _isAvailable,
        onChanged: (value) => _change(() => _isAvailable = value),
      ),
      AdminField(
        label: 'Description (optional)',
        hint: 'What is in it?',
        controller: _description,
        maxLines: 4,
      ),
      FieldLabel(
        label: 'Photo (optional)',
        child: PhotoField(
          category: widget.menu.category,
          url: _photoUrl,
          newPhoto: _newPhoto,
          onChanged: (photo) => _change(() {
            _newPhoto = photo;
            if (photo == null) _photoUrl = null;
          }),
        ),
      ),
    ];
  }
}
