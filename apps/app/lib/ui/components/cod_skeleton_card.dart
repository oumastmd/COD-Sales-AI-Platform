import 'package:flutter/material.dart';

import 'cod_states.dart';

/// A card-sized placeholder while a screen loads.
class CodSkeletonCard extends StatelessWidget {
  const CodSkeletonCard({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => CodSkeleton(height: height);
}
