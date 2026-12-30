import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/saved_photo.dart';

/// A small square photo beside a dish. Tap it to see the whole photo. Only use
/// it for dishes with a photo, so other dishes never get an empty box.
class DishPhoto extends StatelessWidget {
  const DishPhoto({super.key, required this.name, required this.url});

  final String name;
  final String url;

  static const _size = 72.0;

  @override
  Widget build(BuildContext context) {
    // While it loads, or offline when people have not seen it before
    const placeholder = ColoredBox(
      color: AppColors.primaryLight,
      child: Center(child: Icon(Icons.restaurant, color: AppColors.primary)),
    );

    return Semantics(
      container: true, // screen readers read it apart from the dish text
      button: true,
      label: 'Photo of $name',
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _BigPhoto(name: name, url: url),
        ),
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: SizedBox.square(
            dimension: _size,
            // No label here, because the one above is enough
            child: SavedPhoto(
              url: url,
              fit: BoxFit.cover,
              // Uploaded photos are up to 1600 pixels wide. A smaller copy in
              // memory keeps long menus fast. Twice the size, because a wide
              // photo loses its sides in the square.
              cacheWidth: (_size * 2 * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              placeholder: placeholder,
            ),
          ),
        ),
      ),
    );
  }
}

/// The whole photo with the name of the dish. Two fingers zoom in.
class _BigPhoto extends StatelessWidget {
  const _BigPhoto({required this.name, required this.url});

  final String name;
  final String url;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      clipBehavior: Clip.antiAlias, // rounds the corners of the photo too
      child: Column(
        mainAxisSize: MainAxisSize.min, // only as high as the photo needs
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: text.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Close photo',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          // Flexible makes a tall photo smaller instead of overflowing
          Flexible(
            child: InteractiveViewer(
              child: SavedPhoto(
                url: url,
                fit: BoxFit.contain,
                label: 'Photo of $name',
                placeholder: const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Loading photo',
                  ),
                ),
                errorWidget: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'Could not load the photo. Check your internet connection.',
                    style: text.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
