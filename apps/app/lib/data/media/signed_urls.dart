import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A file of Supabase Storage: `chat-media` (what customers and the AI sent) or `product-media` (the photos of the jewels).
typedef StoredFile = ({String bucket, String path});

/// The buckets are private: a file is shown through a link that expires (an hour), made when the screen needs it.
final signedUrlProvider = FutureProvider.autoDispose.family<String, StoredFile>(
  (ref, file) => Supabase.instance.client.storage.from(file.bucket).createSignedUrl(file.path, 3600),
);
