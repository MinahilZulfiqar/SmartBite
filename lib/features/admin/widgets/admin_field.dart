import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/choice_field.dart';

// So the admin forms need only this import
export '../../../core/widgets/choice_field.dart';

/// A text field for the admin forms.
class AdminField extends StatelessWidget {
  const AdminField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.helper,
    this.focusNode,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? helper;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => FieldLabel(
    label: label,
    child: TextFormField(
      controller: controller,
      focusNode: focusNode,
      validator: validator,
      keyboardType: keyboardType,
      minLines: 1,
      maxLines: maxLines,
      autocorrect: false, // it changes names such as "Nashta"
      // Capital letters for normal text, but not for links and numbers
      textCapitalization: keyboardType == null
          ? TextCapitalization.sentences
          : TextCapitalization.none,
      decoration: InputDecoration(
        hintText: hint,
        helperText: helper,
        helperMaxLines: 3,
        errorMaxLines: 3,
      ),
    ),
  );
}
