enum AdNetwork { instagram, facebook }

enum AdFormat { story, reel, post }

/// A Meta ad that brought customers in; its conversations are free for a while.
class Ad {
  const Ad({
    required this.id,
    required this.name,
    required this.network,
    required this.format,
    required this.date,
    required this.productId,
    this.variantLabel = '',
  });

  final String id;
  final String name;
  final AdNetwork network;
  final AdFormat format;
  final DateTime date;
  final String productId;

  /// The variant the ad shows (`Doré`); empty when it shows the product as a whole.
  final String variantLabel;
}
