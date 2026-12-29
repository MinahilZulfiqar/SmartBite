import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formats.dart';
import 'admin_field.dart';

/// Looks like a text field, but opens a calendar.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    this.fieldKey,
    required this.label,
    required this.value,
    required this.firstDate,
    required this.onChanged,
    this.validator,
  });

  /// Lets the form check this field again when another date changes.
  final GlobalKey<FormFieldState<DateTime>>? fieldKey;
  final String label;
  final DateTime? value;
  final DateTime firstDate; // earlier days cannot be chosen
  final ValueChanged<DateTime> onChanged;
  final FormFieldValidator<DateTime>? validator;

  Future<void> _pick(
    BuildContext context,
    FormFieldState<DateTime> field,
  ) async {
    FocusScope.of(context).unfocus(); // hides the keyboard
    final start = value ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      // The calendar must open on a day that can be chosen
      initialDate: start.isBefore(firstDate) ? firstDate : start,
      firstDate: firstDate,
      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
    );
    if (date == null || !field.mounted) return;
    onChanged(date);
    field.didChange(date);
  }

  @override
  Widget build(BuildContext context) => FieldLabel(
    label: label,
    child: FormField<DateTime>(
      key: fieldKey,
      initialValue: value,
      validator: validator,
      builder: (field) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: () => _pick(context, field),
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(
              hintText: 'Choose a day',
              suffixIcon: const Icon(Icons.calendar_today_outlined),
              errorText: field.errorText,
              errorMaxLines: 3,
            ),
            child: value == null
                ? null
                : Text(
                    formatDate(value!),
                    // The same size as a text field
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
          ),
        ),
      ),
    ),
  );
}
