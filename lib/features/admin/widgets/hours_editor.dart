import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/opening_hours.dart';
import 'details_card.dart' show weekdays;

/// Opening hours: one time for the whole week, or a time for each day.
/// In [days], 1 is Monday and 7 is Sunday. A missing day is closed.
class HoursEditor extends StatefulWidget {
  const HoursEditor({super.key, required this.days, required this.onChanged});

  final Map<int, DayHours> days;
  final ValueChanged<Map<int, DayHours>> onChanged;

  @override
  State<HoursEditor> createState() => _HoursEditorState();
}

class _HoursEditorState extends State<HoursEditor> {
  static const _usual = (open: 12 * 60, close: 23 * 60); // 12 PM to 11 PM

  // Most restaurants have the same hours, so we start with that
  late bool _isSameEveryDay =
      widget.days.isEmpty ||
      widget.days.length == 7 && widget.days.values.toSet().length == 1;

  void _setAllDays(DayHours hours) =>
      widget.onChanged({for (var day = 1; day <= 7; day++) day: hours});

  void _setDay(int day, DayHours? hours) {
    final days = {...widget.days};
    hours == null ? days.remove(day) : days[day] = hours;
    widget.onChanged(days);
  }

  void _setSameEveryDay(bool isSame) {
    setState(() => _isSameEveryDay = isSame);
    if (isSame) _setAllDays(widget.days.values.first);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final days = widget.days;

    if (days.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Not added. "Open now" does not work without the hours.',
            style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () {
              setState(() => _isSameEveryDay = true);
              _setAllDays(_usual);
            },
            icon: const Icon(Icons.schedule),
            label: const Text('Add opening hours'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Same hours every day', style: text.bodyMedium),
          value: _isSameEveryDay,
          onChanged: _setSameEveryDay,
        ),
        if (_isSameEveryDay)
          _Times(hours: days.values.first, onChanged: _setAllDays)
        else
          for (final (index, name) in weekdays.indexed) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                days.containsKey(index + 1) ? name : '$name: closed',
                style: text.bodyMedium,
              ),
              value: days.containsKey(index + 1),
              onChanged: (isOpen) =>
                  _setDay(index + 1, isOpen ? days.values.first : null),
            ),
            if (days[index + 1] case final hours?)
              _Times(
                hours: hours,
                onChanged: (hours) => _setDay(index + 1, hours),
              ),
          ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => widget.onChanged({}),
            child: const Text('Remove hours'),
          ),
        ),
      ],
    );
  }
}

/// Two buttons, "Opens" and "Closes", and a note for special cases.
class _Times extends StatelessWidget {
  const _Times({required this.hours, required this.onChanged});

  final DayHours hours;
  final ValueChanged<DayHours> onChanged;

  /// Null when the person closed the clock.
  Future<int?> _pick(BuildContext context, int minutes) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    return time == null ? null : time.hour * 60 + time.minute;
  }

  @override
  Widget build(BuildContext context) {
    final note = hours.open == hours.close
        ? 'The same time means open 24 hours.'
        : hours.close < hours.open
        ? 'Closes after midnight, on the next day.'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: () async {
                final open = await _pick(context, hours.open);
                if (open != null) onChanged((open: open, close: hours.close));
              },
              child: Text('Opens ${formatMinutes(hours.open)}'),
            ),
            OutlinedButton(
              onPressed: () async {
                final close = await _pick(context, hours.close);
                if (close != null) onChanged((open: hours.open, close: close));
              },
              child: Text('Closes ${formatMinutes(hours.close)}'),
            ),
          ],
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(note, style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }
}
