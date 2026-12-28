import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/auth_repository.dart';

/// The fields and main button used by all login screens. It checks the fields,
/// shows a loading circle while waiting, and shows an error if it fails.
class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.fields,
    required this.buttonLabel,
    required this.onSubmit,
  });

  final List<Widget> fields;
  final String buttonLabel;
  final Future<void> Function() onSubmit;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _error;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // hides the keyboard
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
    } catch (error) {
      debugPrint('Login form error: $error');
      if (mounted) setState(() => _error = authErrorMessage(error));
    }
    // "mounted" is false if the screen closed while we were waiting.
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      // Lets the phone offer saved emails and passwords
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in widget.fields) ...[
              field,
              const SizedBox(height: AppSpacing.md),
            ],
            if (_error != null) ...[
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.danger),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            FilledButton(
              // null turns the button off, so nobody can send it twice
              onPressed: _isLoading ? null : _submit,
              child: _isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: 'Please wait',
                      ),
                    )
                  : Text(widget.buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// A text field with its label above it. Password fields get an eye button.
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.validator,
    this.isPassword = false,
    this.keyboardType,
    this.autofillHints,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final String? Function(String?) validator;
  final bool isPassword;
  final TextInputType? keyboardType;
  final List<String>? autofillHints;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _isHidden = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          obscureText: _isHidden,
          keyboardType: widget.keyboardType,
          autofillHints: widget.autofillHints,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: widget.hint,
            errorMaxLines: 2,
            suffixIcon: widget.isPassword
                ? IconButton(
                    tooltip: _isHidden ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _isHidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _isHidden = !_isHidden),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

// Checks for the fields. They return a message if something is wrong, or null
// if the value is fine.

String? validateName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Please enter your name';
  if (name.length > 100) return 'Please use a shorter name';
  return null;
}

String? validateEmail(String? value) {
  // Only a simple check. Supabase sends an email to prove it is real.
  final isEmail = RegExp(r'^\S+@\S+\.\S+$').hasMatch(value?.trim() ?? '');
  return isEmail ? null : 'Please enter a valid email address';
}

String? validateNewPassword(String? value) =>
    (value ?? '').length < 8 ? 'Please use at least 8 characters' : null;

/// For logging in we only check that something was typed.
String? validatePassword(String? value) =>
    (value ?? '').isEmpty ? 'Please enter your password' : null;
