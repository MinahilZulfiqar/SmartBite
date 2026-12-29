import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/admin_restaurant.dart';
import '../../data/models/map_point.dart';
import '../../data/models/opening_hours.dart';
import '../../data/models/restaurant.dart';
import '../../data/repositories/admin_repository.dart';
import 'form_checks.dart';
import 'widgets/admin_async.dart';
import 'widgets/admin_field.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/hours_editor.dart';
import 'widgets/photo_field.dart';

/// Adds a restaurant, or edits one when there is a [restaurantId].
class RestaurantFormScreen extends ConsumerWidget {
  const RestaurantFormScreen({super.key, this.restaurantId});

  final String? restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = restaurantId;
    if (id == null) return const _RestaurantForm();

    final restaurant = ref.watch(adminRestaurantProvider(id));
    // The form keeps its own copy, so a reload never changes what was typed
    if (restaurant.value case final loaded?) {
      return _RestaurantForm(restaurant: loaded);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit restaurant')),
      body: AdminAsync(
        value: restaurant,
        errorTitle: 'Could not load this restaurant',
        onRetry: () => ref.invalidate(adminRestaurantProvider(id)),
        builder: (_) => const SizedBox.shrink(), // never used, see above
      ),
    );
  }
}

class _RestaurantForm extends ConsumerStatefulWidget {
  const _RestaurantForm({this.restaurant});

  final AdminRestaurantPage? restaurant; // null = a new one

  @override
  ConsumerState<_RestaurantForm> createState() => _RestaurantFormState();
}

class _RestaurantFormState extends ConsumerState<_RestaurantForm> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.restaurant?.details;

  late final _name = TextEditingController(text: _old?.name);
  late final _area = TextEditingController(text: _old?.area);
  late final _cuisines = TextEditingController(text: _old?.cuisines.join(', '));
  late final _description = TextEditingController(text: _old?.description);
  late final _address = TextEditingController(text: _old?.address);
  late final _phone = TextEditingController(text: _old?.phone);
  late final _mapPoint = TextEditingController(
    text: _old?.location?.toString(),
  );
  late Category? _category = _old?.category;
  late Availability _availability = _old?.availability ?? Availability.open;
  late Map<int, DayHours> _days = _old?.openingHours.days ?? {};

  late String? _photoUrl = widget.restaurant?.coverImageUrl;
  CoverPhoto? _newPhoto;

  // Set after the first save. If only the photo fails, "Save" then updates the
  // same restaurant instead of adding it twice.
  late String? _id = widget.restaurant?.id;

  bool _hasChanges = false;
  bool _isSaving = false;

  @override
  void dispose() {
    for (final field in [
      _name, _area, _cuisines, _description, _address, _phone, _mapPoint, //
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  /// Runs [change] and remembers that there is something to save.
  void _change(VoidCallback change) => setState(() {
    change();
    _hasChanges = true;
  });

  Future<void> _save() async {
    final problems = _formKey.currentState!.validateGranularly();
    if (problems.isNotEmpty) {
      // The field can be far away from the button, so scroll to it
      await Scrollable.ensureVisible(
        problems.first.context,
        alignment: 0.2,
        duration: const Duration(milliseconds: 300),
      );
      return;
    }
    FocusScope.of(context).unfocus(); // hides the keyboard
    setState(() => _isSaving = true);

    final isNew = widget.restaurant == null;
    final repository = ref.read(adminRepositoryProvider);
    var detailsAreSaved = false;
    try {
      final id = _id = await repository.saveDetails(_id, _details());
      detailsAreSaved = true;
      if (_newPhoto case final photo?) {
        await repository.saveCoverPhoto(id, photo);
      } else if (_photoUrl == null &&
          widget.restaurant?.coverImageUrl != null) {
        await repository.removeCoverPhoto(id);
      }
      if (!mounted) return;
      reloadRestaurants(ref, id: id);
      showMessage(context, isNew ? 'Saved as a draft' : 'Changes saved');
      isNew
          ? context.pushReplacement(AppRoutes.adminRestaurant(id))
          : context.pop();
    } catch (error) {
      debugPrint('Save restaurant: $error');
      if (!mounted) return;
      if (detailsAreSaved) reloadRestaurants(ref, id: _id);
      setState(() => _isSaving = false);
      showMessage(
        context,
        detailsAreSaved
            ? 'The details are saved, but the photo is not. Please try again.'
            : adminErrorMessage(error),
      );
    }
  }

  RestaurantDetails _details() => RestaurantDetails(
    name: _name.text.trim(),
    category: _category!, // the form has checked that it is not empty
    area: _area.text.trim(),
    cuisines: splitCuisines(_cuisines.text),
    description: _textOrNull(_description),
    address: _textOrNull(_address),
    phone: _textOrNull(_phone),
    openingHours: OpeningHours(_days),
    availability: _availability,
    location: MapPoint.parse(_mapPoint.text),
  );

  /// Empty fields are saved as "nothing", so the app can hide them.
  static String? _textOrNull(TextEditingController field) {
    final text = field.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _askToLeave() async {
    final isSure = await confirm(
      context,
      title: 'Leave without saving?',
      message: 'Your changes will be lost.',
      action: 'Leave',
      isDanger: true,
    );
    if (isSure && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.restaurant == null;

    return PopScope(
      // Stops the back button when there is something to lose
      canPop: !_hasChanges && !_isSaving,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_isSaving) _askToLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(isNew ? 'Add restaurant' : 'Edit restaurant'),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton(
            onPressed: _isSaving ? null : _save,
            child: Text(
              _isSaving
                  ? 'Saving…'
                  : isNew
                  ? 'Save as draft'
                  : 'Save changes',
            ),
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

  List<Widget> _fields() => [
    FieldLabel(
      label: 'Cover photo (optional)',
      child: PhotoField(
        category: _category ?? Category.desi,
        url: _photoUrl,
        newPhoto: _newPhoto,
        onChanged: (photo) => _change(() {
          _newPhoto = photo;
          if (photo == null) _photoUrl = null;
        }),
      ),
    ),
    AdminField(
      label: 'Name',
      hint: 'Restaurant name',
      controller: _name,
      validator: checkName,
    ),
    FieldLabel(
      label: 'Category',
      child: DropdownButtonFormField<Category>(
        initialValue: _category,
        isExpanded: true,
        hint: const Text('Choose one'),
        items: [
          for (final category in Category.values)
            DropdownMenuItem(value: category, child: Text(category.label)),
        ],
        onChanged: (category) => _change(() => _category = category),
        validator: (category) =>
            category == null ? 'Please choose a category' : null,
      ),
    ),
    AdminField(
      label: 'Area',
      hint: 'For example Gulberg',
      controller: _area,
      validator: checkArea,
      helper: 'Write it the same way every time, because people filter by it.',
    ),
    AdminField(
      label: 'Cuisines (optional)',
      hint: 'For example Pakistani, BBQ',
      controller: _cuisines,
      helper: 'Put a comma between them.',
    ),
    AdminField(
      label: 'Description (optional)',
      hint: 'One or two short sentences',
      controller: _description,
      maxLines: 4,
    ),
    AdminField(
      label: 'Address (optional)',
      hint: 'Street and area',
      controller: _address,
      maxLines: 3,
    ),
    AdminField(
      label: 'Phone (optional)',
      hint: '042 3576 0000',
      controller: _phone,
      validator: checkPhone,
      keyboardType: TextInputType.phone,
    ),
    FieldLabel(
      label: 'Availability',
      child: DropdownButtonFormField<Availability>(
        initialValue: _availability,
        isExpanded: true,
        items: [
          for (final availability in Availability.values)
            DropdownMenuItem(
              value: availability,
              child: Text(availability.label),
            ),
        ],
        onChanged: (value) => _change(() => _availability = value!),
      ),
    ),
    FieldLabel(
      label: 'Opening hours (optional)',
      child: HoursEditor(
        days: _days,
        onChanged: (days) => _change(() => _days = days),
      ),
    ),
    AdminField(
      label: 'Map coordinates (optional)',
      hint: '31.5110, 74.3510',
      controller: _mapPoint,
      validator: checkMapPoint,
      // A normal keyboard, because number keyboards have no comma
      keyboardType: TextInputType.text,
      helper:
          'In Google Maps, hold your finger on the place and copy the two '
          'numbers.',
    ),
  ];
}
