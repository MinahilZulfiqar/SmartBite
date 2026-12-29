import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/pick_photo.dart';
import '../../../core/widgets/restaurant_photo.dart';
import '../../../data/models/restaurant.dart' show Category;
import '../../../data/repositories/admin_repository.dart';
import 'admin_async.dart';

/// Shows the photo of a restaurant or dish and lets the admin choose another one. Nothing is
/// uploaded here. That happens when the form is saved.
class PhotoField extends ConsumerWidget {
  const PhotoField({
    super.key,
    required this.category,
    required this.url,
    required this.newPhoto,
    required this.onChanged,
  });

  final Category category;
  final String? url; // the saved photo
  final PhotoFile? newPhoto; // chosen now, not saved yet

  /// Gets null when the photo is removed.
  final ValueChanged<PhotoFile?> onChanged;

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    String? problem;
    try {
      final bytes = await ref.read(pickPhotoProvider)();
      if (bytes == null) return; // changed their mind
      final photo = PhotoFile.fromBytes(bytes);
      if (photo == null) {
        problem = 'Please choose a JPEG, PNG or WebP photo.';
      } else if (bytes.length > PhotoFile.maxBytes) {
        problem = 'This photo is bigger than 5 MB. Please choose another one.';
      } else {
        onChanged(photo);
      }
    } catch (error) {
      debugPrint('Choose photo: $error');
      problem = 'Could not open this photo. Please choose another one.';
    }
    if (problem != null && context.mounted) showMessage(context, problem);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = newPhoto;
    final hasPhoto = photo != null || url != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: photo != null
              ? Image.memory(
                  photo.bytes,
                  height: 160,
                  fit: BoxFit.cover,
                  semanticLabel: 'New photo',
                )
              : RestaurantPhoto(category: category, url: url, height: 160),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: () => _choose(context, ref),
              icon: const Icon(Icons.photo_outlined),
              label: Text(hasPhoto ? 'Change photo' : 'Choose photo'),
            ),
            if (hasPhoto)
              TextButton(
                onPressed: () => onChanged(null),
                child: const Text('Remove photo'),
              ),
          ],
        ),
      ],
    );
  }
}
