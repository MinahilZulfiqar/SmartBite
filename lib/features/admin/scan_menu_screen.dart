import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show ImageSource, XFile;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formats.dart';
import '../../core/utils/pick_photo.dart';
import '../../core/utils/read_menu_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/menu_draft.dart';
import '../../data/repositories/admin_repository.dart';
import 'widgets/admin_async.dart';

/// Turns a photo of a printed menu into a draft with dishes:
///
/// 1. The phone reads the text and shows it. This needs no internet.
/// 2. After "Find the dishes", the photo and text go to our Supabase function.
///    It asks the AI, saves a draft and gives back the dishes.
///
/// Nothing is published here.
class ScanMenuScreen extends ConsumerStatefulWidget {
  const ScanMenuScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  ConsumerState<ScanMenuScreen> createState() => _ScanMenuScreenState();
}

class _ScanMenuScreenState extends ConsumerState<ScanMenuScreen> {
  bool _isBusy = false;
  bool _isFinding = false; // waiting for the AI
  bool _failed = false;
  XFile? _photo;
  String? _text; // null until a photo was read
  MenuDraft? _draft; // null until the AI found the dishes

  Future<void> _scan(ImageSource source) async {
    // Busy from the first tap, so a second tap cannot open the camera twice
    setState(() => _isBusy = true);
    try {
      final photo = await ref.read(pickMenuPhotoProvider)(source);
      if (photo == null) return; // changed their mind, so keep the old text
      final text = await ref.read(readMenuTextProvider)(photo.path);
      if (!mounted) return;
      setState(() {
        _photo = photo;
        _text = text.trim();
        _draft = null; // it belongs to the photo before
        _failed = false;
      });
    } catch (error) {
      debugPrint('Scan menu: $error');
      if (!mounted) return;
      setState(() {
        _text = null;
        _draft = null;
        _failed = true;
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _findDishes() async {
    setState(() => _isBusy = _isFinding = true);
    String? problem;
    try {
      final photo = PhotoFile.fromBytes(await _photo!.readAsBytes());
      if (photo == null) {
        problem = 'Please use a JPEG, PNG or WebP photo.';
      } else {
        final draft = await ref
            .read(adminRepositoryProvider)
            .scanMenu(widget.restaurantId, photo, _text!);
        if (mounted) setState(() => _draft = draft);
      }
    } catch (error) {
      debugPrint('Find dishes: $error');
      problem = scanErrorMessage(error);
    } finally {
      if (mounted) setState(() => _isBusy = _isFinding = false);
    }
    // The text stays on the screen, so people can tap the button again
    if (problem != null && mounted) showMessage(context, problem);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan menu')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                onPressed: _isBusy ? null : () => _scan(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Take photo'),
              ),
              OutlinedButton.icon(
                onPressed: _isBusy ? null : () => _scan(ImageSource.gallery),
                icon: const Icon(Icons.photo_outlined),
                label: const Text('Choose photo'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _buildResult(),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final text = _text;
    if (_isBusy) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          spacing: AppSpacing.md,
          children: [
            const CircularProgressIndicator(semanticsLabel: 'Reading the menu'),
            if (_isFinding)
              const Text(
                'Finding the dishes. This can take up to a minute and a half, so please stay on this page.',
                textAlign: TextAlign.center,
              ),
          ],
        ),
      );
    }
    if (_failed) {
      return const EmptyState(
        icon: Icons.error_outline,
        title: 'Could not read this photo',
        message: 'Please try again or use another photo. If the camera does not open, choose a photo instead.',
      );
    }
    if (text == null) {
      return const EmptyState(
        icon: Icons.document_scanner_outlined,
        title: 'Scan a printed menu',
        message: 'Hold the phone straight above one page, in good light, so the prices are easy to read.',
      );
    }
    if (isTooLittleText(text)) {
      return const EmptyState(
        icon: Icons.image_search_outlined,
        title: 'Please use a clearer photo',
        message: 'We found very little text. Go closer, use more light and keep the phone still.',
      );
    }
    final draft = _draft;
    if (draft != null) return _DraftDishes(draft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text('Text we found', style: Theme.of(context).textTheme.titleLarge),
        const Text('Some words or prices can be wrong. Nothing is saved yet.'),
        FilledButton.icon(
          onPressed: _findDishes,
          icon: const Icon(Icons.auto_awesome_outlined),
          label: const Text('Find the dishes'),
        ),
        const Text('This sends the photo and the text to an AI service.'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SelectableText(text),
          ),
        ),
      ],
    );
  }
}

/// The dishes of the draft, by section. Only to look at for now.
class _DraftDishes extends StatelessWidget {
  const _DraftDishes(this.draft);

  final MenuDraft draft;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final count = draft.dishes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          count == 1 ? '1 dish found' : '$count dishes found',
          style: text.titleLarge,
        ),
        const Text(
          'Saved as a draft. Nobody can see it in the app. Please compare it with the printed menu.',
        ),
        for (final MapEntry(key: section, value: dishes)
            in draft.sections.entries) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            section.isEmpty ? 'No section' : section,
            style: text.titleMedium,
          ),
          for (final dish in dishes) _DraftDishCard(dish),
        ],
      ],
    );
  }
}

class _DraftDishCard extends StatelessWidget {
  const _DraftDishCard(this.dish);

  final DraftDish dish;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final portion = dish.portion;
    final price = dish.price;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(dish.name, style: text.titleMedium),
            Text(
              [
                ?portion?.label,
                price == null ? 'Price not found' : formatRupees(price),
              ].join(': '),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: price == null ? AppColors.danger : null,
              ),
            ),
            if (dish.description.isNotEmpty) Text(dish.description),
          ],
        ),
      ),
    );
  }
}
