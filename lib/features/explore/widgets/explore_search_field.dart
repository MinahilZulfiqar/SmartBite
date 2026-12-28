import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../explore_provider.dart';

/// The search field. It searches on every letter, which is fast because the
/// data is already on the phone.
class ExploreSearchField extends ConsumerStatefulWidget {
  const ExploreSearchField({super.key});

  @override
  ConsumerState<ExploreSearchField> createState() => _ExploreSearchFieldState();
}

class _ExploreSearchFieldState extends ConsumerState<ExploreSearchField> {
  // Starts with the saved text, in case Home changed it before this opened
  late final _searchText = TextEditingController(
    text: ref.read(exploreFilterProvider).query,
  );

  @override
  void dispose() {
    _searchText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(exploreFilterProvider.notifier);
    final searchFocus = ref.watch(exploreSearchFocusProvider);
    final query = ref.watch(exploreFilterProvider.select((f) => f.query));

    // When the search is cleared somewhere else, clear the field too
    ref.listen(exploreFilterProvider, (previous, next) {
      if (next.query != _searchText.text) _searchText.text = next.query;
    });

    return TextField(
      controller: _searchText,
      focusNode: searchFocus,
      onChanged: notifier.search,
      // Closes the keyboard, also when another tab is tapped
      onTapOutside: (_) => searchFocus.unfocus(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Restaurant, cuisine or dish',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () => notifier.search(''),
                icon: const Icon(Icons.close),
              ),
      ),
    );
  }
}
