import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/media/signed_urls.dart';

/// A picture kept in Supabase Storage, shown through a short-lived link. While the link is made, or if the file cannot be
/// read, [fallback] is shown (the drawing of the jewel).
class CodStoredImage extends ConsumerWidget {
  const CodStoredImage({super.key, required this.bucket, required this.path, required this.width, required this.height, required this.fallback, this.semanticLabel});

  final String bucket;
  final String path;
  final double width;
  final double height;
  final Widget fallback;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(signedUrlProvider((bucket: bucket, path: path)));
    return SizedBox(
      width: width,
      height: height,
      child: url.when(
        data: (link) => Image.network(link, fit: BoxFit.cover, semanticLabel: semanticLabel, errorBuilder: (_, _, _) => fallback),
        loading: () => fallback,
        error: (_, _) => fallback,
      ),
    );
  }
}
