import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/pick_photo.dart';
import '../../core/utils/read_menu_text.dart';
import '../../core/widgets/empty_state.dart';

/// Reads the text from a photo of a printed menu and shows it. Nothing is saved
/// or published here.
class ScanMenuScreen extends ConsumerStatefulWidget {
  const ScanMenuScreen({super.key});

  @override
  ConsumerState<ScanMenuScreen> createState() => _ScanMenuScreenState();
}

class _ScanMenuScreenState extends ConsumerState<ScanMenuScreen> {
  bool _isBusy = false;
  bool _failed = false;
  String? _text; // null until a photo was read

  Future<void> _scan(ImageSource source) async {
    // Busy from the first tap, so a second tap cannot open the camera twice
    setState(() => _isBusy = true);
    try {
      final path = await ref.read(pickMenuPhotoProvider)(source);
      if (path == null) return; // changed their mind, so keep the old text
      final text = await ref.read(readMenuTextProvider)(path);
      if (!mounted) return;
      setState(() {
        _text = text.trim();
        _failed = false;
      });
    } catch (error) {
      debugPrint('Scan menu: $error');
      if (!mounted) return;
      setState(() {
        _text = null;
        _failed = true;
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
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
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Reading the menu'),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text('Text we found', style: Theme.of(context).textTheme.titleLarge),
        const Text('Some words or prices can be wrong. Nothing is saved yet.'),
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
