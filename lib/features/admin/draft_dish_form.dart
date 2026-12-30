import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formats.dart';
import '../../core/widgets/people_stepper.dart';
import '../../data/models/menu.dart';
import '../../data/models/menu_draft.dart';
import 'form_checks.dart';
import 'widgets/admin_field.dart';
import 'widgets/draft_photo.dart';
import 'widgets/form_guard.dart';

/// Corrects one dish of a draft. It gives the changed dish back to the draft
/// page, which saves it.
class DraftDishForm extends StatefulWidget {
  const DraftDishForm({super.key, required this.dish, required this.photoPath});

  final DraftDish dish;
  final String photoPath;

  @override
  State<DraftDishForm> createState() => _DraftDishFormState();
}

class _DraftDishFormState extends State<DraftDishForm> {
  final _formKey = GlobalKey<FormState>();
  late final _section = TextEditingController(text: widget.dish.section);
  late final _name = TextEditingController(text: widget.dish.name);
  late final _price = TextEditingController(
    text: widget.dish.price?.toString(),
  );
  late final _description = TextEditingController(
    text: widget.dish.description,
  );
  late Portion _portion = widget.dish.portion;
  late Course? _course = widget.dish.course;
  late int _serves = widget.dish.serves;
  bool _hasChanges = false;

  @override
  void dispose() {
    for (final field in [_section, _name, _price, _description]) {
      field.dispose();
    }
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _hasChanges = true;
  });

  void _done() {
    if (!checkForm(_formKey)) return;
    Navigator.pop(
      context,
      DraftDish(
        id: widget.dish.id,
        name: _name.text.trim(),
        section: _section.text.trim(),
        description: _description.text.trim(),
        portion: _portion,
        price: parsePrice(_price.text),
        course: _course, // can stay empty, the draft page reminds people
        serves: _portion == Portion.serves2 ? 2 : _serves,
        isIncluded: widget.dish.isIncluded,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FormGuard(
    hasChanges: _hasChanges,
    isSaving: false,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Correct dish'),
        actions: [
          IconButton(
            tooltip: 'Open the menu photo',
            onPressed: () => showDraftPhoto(context, widget.photoPath),
            icon: const Icon(Icons.image_outlined),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.md),
        child: FilledButton(
          onPressed: _done,
          child: const Text('Save changes'),
        ),
      ),
      body: Form(
        key: _formKey,
        onChanged: () {
          if (!_hasChanges) setState(() => _hasChanges = true);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              AdminField(
                label: 'Section (optional)',
                hint: 'For example BBQ or Drinks',
                controller: _section,
              ),
              AdminField(
                label: 'Dish name',
                hint: 'For example Chicken Karahi',
                controller: _name,
                validator: checkName,
              ),
              ChoiceField<Course?>(
                label: 'Course',
                choices: {
                  for (final course in Course.values) course: course.label,
                },
                selected: _course,
                onSelected: (course) => _change(() => _course = course),
              ),
              ChoiceField<Portion>(
                label: 'Portion',
                choices: {
                  for (final portion in Portion.values) portion: portion.label,
                },
                selected: _portion,
                onSelected: (portion) => _change(() => _portion = portion),
              ),
              AdminField(
                label: 'Price (Rs.)',
                hint: 'For example 1250',
                controller: _price,
                validator: checkPrice,
                keyboardType: TextInputType.number,
              ),
              // "Serves 2" already says it
              if (_portion != Portion.serves2)
                PeopleStepper(
                  label: 'People served',
                  people: _serves,
                  onChanged: (people) => _change(() => _serves = people),
                ),
              AdminField(
                label: 'Description (optional)',
                hint: 'What is in it?',
                controller: _description,
                maxLines: 4,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
