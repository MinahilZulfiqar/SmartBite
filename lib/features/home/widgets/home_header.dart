import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/repositories/auth_repository.dart';

/// City, avatar, greeting and the main question.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    // Empty for guests, and until the profile has loaded
    final fullName = ref.watch(profileProvider).value?.fullName ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Lahore, Pakistan',
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: 'Open profile',
              padding: EdgeInsets.zero,
              onPressed: () => context.go(AppRoutes.profile),
              icon: const UserAvatar(radius: 22),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(greeting(DateTime.now(), fullName), style: text.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        Text('What are you craving?', style: text.headlineMedium),
      ],
    );
  }
}

/// "Good morning, Ayesha", or only "Good morning" when there is no name.
String greeting(DateTime now, String fullName) {
  final words = switch (now.hour) {
    >= 5 && < 12 => 'Good morning',
    >= 12 && < 17 => 'Good afternoon',
    _ => 'Good evening', // also late at night
  };
  final firstName = fullName.trim().split(' ').first;
  return firstName.isEmpty ? words : '$words, $firstName';
}
