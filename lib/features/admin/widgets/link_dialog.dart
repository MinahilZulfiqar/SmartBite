import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/restaurant_link.dart';
import '../../../data/repositories/admin_repository.dart';
import '../form_checks.dart';
import 'admin_field.dart';

/// The same words as the buttons on the restaurant page.
String linkTypeLabel(LinkType type) => switch (type) {
  LinkType.order => 'Order Online',
  LinkType.booking => 'Book a Table',
};

/// Adds a link, or changes [link]. True when it was saved.
Future<bool> showLinkDialog(
  BuildContext context,
  String restaurantId,
  RestaurantLink? link,
) async {
  final isSaved = await showDialog<bool>(
    context: context,
    barrierDismissible: false, // a tap outside must not lose the typed link
    builder: (context) => _LinkDialog(restaurantId: restaurantId, link: link),
  );
  return isSaved ?? false;
}

class _LinkDialog extends ConsumerStatefulWidget {
  const _LinkDialog({required this.restaurantId, required this.link});

  final String restaurantId;
  final RestaurantLink? link;

  @override
  ConsumerState<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends ConsumerState<_LinkDialog> {
  // The app opens the website before a delivery app. It finds the website by
  // this word in the label, so the admin chooses it instead of typing it.
  static const _websiteLabel = 'Restaurant website';

  final _formKey = GlobalKey<FormState>();
  late LinkType _type = widget.link?.type ?? LinkType.order;
  late bool _isWebsite = widget.link?.isWebsite ?? true;
  late final _name = TextEditingController(
    text: _isWebsite ? '' : widget.link?.label,
  );
  late final _url = TextEditingController(text: widget.link?.url);
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .saveLink(
            widget.restaurantId,
            RestaurantLink(
              id: widget.link?.id,
              type: _type,
              label: _isWebsite ? _websiteLabel : _name.text.trim(),
              url: completeUrl(_url.text),
            ),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      debugPrint('Save link: $error');
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = adminErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOrder = _type == LinkType.order;

    return AlertDialog(
      title: Text(widget.link == null ? 'Add link' : 'Edit link'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            _Choice(
              label: 'Button in the app',
              choices: {
                for (final type in LinkType.values) type: linkTypeLabel(type),
              },
              selected: _type,
              onSelected: (type) => setState(() => _type = type),
            ),
            _Choice(
              label: 'Where does it go?',
              choices: {
                true: _websiteLabel,
                false: isOrder ? 'Delivery app' : 'Booking app',
              },
              selected: _isWebsite,
              onSelected: (value) => setState(() => _isWebsite = value),
            ),
            if (!_isWebsite)
              AdminField(
                label: isOrder ? 'Delivery app name' : 'Booking app name',
                hint: isOrder ? 'For example Foodpanda' : 'Name of the app',
                controller: _name,
                validator: checkAppName,
              ),
            AdminField(
              label: 'Link',
              hint: 'https://…',
              controller: _url,
              validator: checkUrl,
              keyboardType: TextInputType.url,
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving…' : 'Save link'),
        ),
      ],
    );
  }
}

/// A label with chips under it. Exactly one is selected.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.choices,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Map<T, String> choices;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => FieldLabel(
    label: label,
    child: Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final MapEntry(:key, :value) in choices.entries)
          ChoiceChip(
            label: Text(value),
            selected: key == selected,
            onSelected: (_) => onSelected(key),
          ),
      ],
    ),
  );
}
