import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formats.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/deal.dart';
import '../../data/repositories/admin_repository.dart';
import 'form_checks.dart';
import 'widgets/admin_async.dart';
import 'widgets/admin_deal_card.dart';
import 'widgets/admin_field.dart';
import 'widgets/date_field.dart';
import 'widgets/form_guard.dart';

/// Adds a deal, or edits one when there is a [dealId].
class DealFormScreen extends ConsumerWidget {
  const DealFormScreen({super.key, required this.restaurantId, this.dealId});

  final String restaurantId;
  final String? dealId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (dealId == null) return _DealForm(restaurantId: restaurantId);

    final provider = adminDealsProvider(restaurantId);
    final deals = ref.watch(provider);
    final deal = deals.value?.where((deal) => deal.id == dealId).firstOrNull;
    if (deal != null) return _DealForm(restaurantId: restaurantId, deal: deal);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit deal')),
      body: AdminAsync(
        value: deals,
        errorTitle: 'Could not load this deal',
        onRetry: () => ref.invalidate(provider),
        builder: (_) => const EmptyState(
          icon: Icons.search_off,
          title: 'This deal is gone',
          message: 'It may be deleted already.',
        ),
      ),
    );
  }
}

class _DealForm extends ConsumerStatefulWidget {
  const _DealForm({required this.restaurantId, this.deal});

  final String restaurantId;
  final Deal? deal; // null = a new one

  @override
  ConsumerState<_DealForm> createState() => _DealFormState();
}

class _DealFormState extends ConsumerState<_DealForm> {
  final _formKey = GlobalKey<FormState>();
  final _endKey = GlobalKey<FormFieldState<DateTime>>();

  // The deal as it was when the form opened
  late final _old = widget.deal;

  // We make the id here and not in the database, so trying again after bad
  // internet never adds the same deal twice
  late final _id = _old?.id ?? const Uuid().v4();

  late final _title = TextEditingController(text: _old?.title);
  late final _bank = TextEditingController(text: _old?.bankName);
  late final _code = TextEditingController(text: _old?.promoCode);
  late final _percent = TextEditingController(
    text: _old?.discountPercent?.toString(),
  );
  late final _description = TextEditingController(text: _old?.description);
  late DealType _type = _old?.type ?? DealType.restaurant;
  late DateTime _startsOn =
      _old?.startsOn ?? DateUtils.dateOnly(DateTime.now());
  late DateTime? _endsOn = _old?.endsOn;

  bool _hasChanges = false;
  bool _isSaving = false;

  @override
  void dispose() {
    for (final field in [_title, _bank, _code, _percent, _description]) {
      field.dispose();
    }
    super.dispose();
  }

  Deal _deal() {
    final description = _description.text.trim();
    return Deal(
      id: _id,
      title: _title.text.trim(),
      description: description.isEmpty ? null : description,
      discountPercent: int.tryParse(_percent.text.trim()),
      type: _type,
      // The database refuses a bank or a code on another type of deal
      bankName: _type == DealType.bankCard ? _bank.text.trim() : null,
      promoCode: _type == DealType.sbSpecial ? _code.text.trim() : null,
      startsOn: _startsOn,
      endsOn: _endsOn!, // checked before
    );
  }

  Future<void> _save() async {
    if (!checkForm(_formKey)) return;
    FocusScope.of(context).unfocus(); // hides the keyboard
    setState(() => _isSaving = true);
    try {
      final deal = _deal();
      await ref
          .read(adminRepositoryProvider)
          .saveDeal(widget.restaurantId, deal, isNew: _old == null);
      if (!mounted) return;
      reloadRestaurants(ref, id: widget.restaurantId);
      showMessage(context, '${deal.title} saved');
      context.pop();
    } catch (error) {
      debugPrint('Save deal: $error');
      if (!mounted) return;
      setState(() => _isSaving = false);
      showMessage(context, adminErrorMessage(error));
    }
  }

  /// Tells the admin if people will see the deal with these dates.
  String? _dateHint() {
    final end = _endsOn;
    if (end == null || end.isBefore(_startsOn)) return null;
    return switch (_deal().stateOn(DateTime.now())) {
      DealState.active => 'People see this deal until ${formatDate(end)}.',
      DealState.upcoming =>
        'People see this deal from ${formatDate(_startsOn)}.',
      DealState.ended => 'This deal has ended, so people do not see it.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isNew = _old == null;

    return FormGuard(
      hasChanges: _hasChanges,
      isSaving: _isSaving,
      child: Scaffold(
        appBar: AppBar(title: Text(isNew ? 'Add deal' : 'Edit deal')),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton(
            onPressed: _isSaving ? null : _save,
            child: Text(
              _isSaving
                  ? 'Saving…'
                  : isNew
                  ? 'Save deal'
                  : 'Save changes',
            ),
          ),
        ),
        // Nothing can be changed while it is saving
        body: AbsorbPointer(
          absorbing: _isSaving,
          child: Form(
            key: _formKey,
            onChanged: () {
              if (!_hasChanges) setState(() => _hasChanges = true);
            },
            // Not a ListView: that forgets fields outside the screen, and then
            // they would not be checked
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: _fields(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields() {
    final hint = _dateHint();
    return [
      ChoiceField(
        label: 'Type of deal',
        choices: {
          for (final type in DealType.values) type: dealTypeLabel(type),
        },
        selected: _type,
        onSelected: (type) => setState(() {
          _type = type;
          _hasChanges = true;
        }),
      ),
      if (_type == DealType.bankCard)
        AdminField(
          key: const ValueKey('bank'),
          label: 'Bank name',
          hint: 'The bank of the card',
          controller: _bank,
          validator: checkBankName,
        ),
      if (_type == DealType.sbSpecial)
        AdminField(
          key: const ValueKey('code'),
          label: 'Promo code',
          hint: 'The code from the restaurant',
          helper:
              'Type it exactly as the restaurant gave it. Everyone can see '
              'it and use it on the restaurant\'s website.',
          controller: _code,
          validator: checkPromoCode,
          keyboardType: TextInputType.text, // no automatic capital letters
        ),
      AdminField(
        label: 'Title',
        hint: 'For example Weekday Dinner Deal',
        controller: _title,
        validator: checkDealTitle,
      ),
      AdminField(
        label: 'Discount in % (optional)',
        hint: 'For example 20',
        helper: 'Leave it empty for deals such as "Buy 1 get 1".',
        controller: _percent,
        validator: checkPercent,
        keyboardType: TextInputType.number,
      ),
      DateField(
        label: 'Start date',
        value: _startsOn,
        firstDate: DateTime(2020),
        onChanged: (date) {
          setState(() => _startsOn = date);
          // The end date can be wrong now, so say it straight away
          if (_endsOn != null) _endKey.currentState?.validate();
        },
      ),
      DateField(
        fieldKey: _endKey,
        label: 'End date (last day of the deal)',
        value: _endsOn,
        firstDate: _startsOn, // the calendar does not offer earlier days
        onChanged: (date) {
          setState(() => _endsOn = date);
          _endKey.currentState?.validate();
        },
        validator: (_) => checkEndDate(_startsOn, _endsOn),
      ),
      if (hint != null)
        Text(hint, style: Theme.of(context).textTheme.bodySmall),
      AdminField(
        label: 'Terms (optional)',
        hint: 'For example Monday to Thursday, dine-in only',
        controller: _description,
        maxLines: 4,
      ),
    ];
  }
}
