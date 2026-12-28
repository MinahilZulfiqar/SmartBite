import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/auth_repository.dart';
import '../theme/app_theme.dart';
import '../utils/formats.dart';

/// Purple circle with the user's initials. Guests see a person icon.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({super.key, required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(userIdProvider) == null;
    // Until the name has loaded, use the first letter of the email
    final name = ref.watch(profileProvider).value?.fullName ?? '';
    final email = ref.watch(authRepositoryProvider).email ?? '';
    final initials = initialsOf(name.isEmpty ? email : name);

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      child: isGuest || initials.isEmpty
          ? Icon(Icons.person, size: radius, color: Colors.white)
          : Text(
              initials,
              // The circle does not grow, so the letters must not grow either
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: radius * 0.7,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
    );
  }
}
