import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/find_me.dart';
import '../explore_provider.dart';

/// Puts the nearest restaurants first. We ask for the location only after a
/// tap, never when the app opens.
class NearMeChip extends ConsumerStatefulWidget {
  const NearMeChip({super.key});

  @override
  ConsumerState<NearMeChip> createState() => _NearMeChipState();
}

class _NearMeChipState extends ConsumerState<NearMeChip> {
  bool _isFinding = false;

  Future<void> _turnOn() async {
    setState(() => _isFinding = true);
    try {
      final me = await ref.read(findMeProvider)();
      if (mounted) ref.read(nearMeProvider.notifier).turnOn(me);
    } on LocationProblem catch (problem) {
      _showProblem(problem);
    } catch (error) {
      debugPrint('Near me: $error'); // for example, it took too long
      _showProblem(
        const LocationProblem('Could not find your location. Try again.'),
      );
    } finally {
      if (mounted) setState(() => _isFinding = false);
    }
  }

  void _showProblem(LocationProblem problem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(problem.message),
          // Without this, a message with a button never goes away
          persist: false,
          action: problem.isBlocked
              ? const SnackBarAction(
                  label: 'Settings',
                  onPressed: Geolocator.openAppSettings,
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isOn = ref.watch(nearMeProvider) != null;

    return FilterChip(
      label: Text(_isFinding ? 'Finding you…' : 'Near me'),
      selected: isOn,
      onSelected: _isFinding
          ? null
          : (_) =>
                isOn ? ref.read(nearMeProvider.notifier).turnOff() : _turnOn(),
    );
  }
}
