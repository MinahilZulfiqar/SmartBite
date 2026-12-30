import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/admin_repository.dart';

/// The photo of the printed menu. Tap it to see all of it.
class DraftPhoto extends StatelessWidget {
  const DraftPhoto({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Open the menu photo',
    child: InkWell(
      onTap: () => showDraftPhoto(context, path),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        child: SizedBox(
          height: 180,
          width: double.infinity,
          child: ColoredBox(
            color: AppColors.adminLight,
            child: _Photo(path: path, fit: BoxFit.cover),
          ),
        ),
      ),
    ),
  );
}

/// Opens the whole photo. Two fingers zoom in, to read small prices.
Future<void> showDraftPhoto(BuildContext context, String path) => showDialog(
  context: context,
  builder: (context) => Dialog.fullscreen(
    child: Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            tooltip: 'Close photo',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ),
        Expanded(
          child: InteractiveViewer(
            maxScale: 6,
            child: Center(
              child: _Photo(path: path, fit: BoxFit.contain),
            ),
          ),
        ),
      ],
    ),
  ),
);

class _Photo extends ConsumerWidget {
  const _Photo({required this.path, required this.fit});

  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const problem = Center(child: Text('Could not load the menu photo.'));
    return ref
        .watch(draftPhotoProvider(path))
        .when(
          loading: () => const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading photo'),
          ),
          error: (error, stackTrace) => problem,
          data: (bytes) => Image.memory(
            bytes,
            fit: fit,
            alignment: Alignment.topCenter,
            errorBuilder: (context, error, stackTrace) => problem,
          ),
        );
  }
}
