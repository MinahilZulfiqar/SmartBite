import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../offline/saved_restaurants.dart'; // OFFLINE

/// Keeps photos on the phone after people have seen them. When there are more
/// than 100, the ones that were not used for the longest time are deleted, but
/// never a photo from the last day. A photo that nobody saw for 30 days is
/// deleted too. In Chrome, photos are not kept.
///
/// It is a provider, so tests can use a fake one.
final photoCacheProvider = Provider<BaseCacheManager>(
  (ref) => CacheManager(
    Config(
      'smartbite_photos', // the name of the folder
      maxNrOfCacheObjects: 100,
      stalePeriod: const Duration(days: 30),
    ),
  ),
);

/// A photo from the internet that also shows offline, if people have seen it
/// before. All photos in the app use this widget.
class SavedPhoto extends ConsumerWidget {
  const SavedPhoto({
    super.key,
    required this.url,
    required this.fit,
    required this.placeholder,
    this.errorWidget,
    this.cacheWidth,
    this.label,
  });

  final String url;
  final BoxFit fit;
  final Widget placeholder; // while it loads
  final Widget? errorWidget; // empty = show the placeholder
  final int? cacheWidth; // a smaller copy in memory, for small photos
  final String? label; // for screen readers; empty = they skip the photo

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = CachedNetworkImage(
      // OFFLINE start: a new key after each load of the restaurants. So a photo
      // that failed is tried again when the internet is back.
      key: ValueKey(ref.watch(dataTimeProvider)),
      // OFFLINE end
      imageUrl: url,
      cacheManager: ref.watch(photoCacheProvider),
      fit: fit,
      memCacheWidth: cacheWidth,
      placeholder: (context, url) => placeholder,
      errorWidget: (context, url, error) => errorWidget ?? placeholder,
    );
    return label == null
        ? ExcludeSemantics(child: photo)
        : Semantics(image: true, label: label, child: photo);
  }
}
