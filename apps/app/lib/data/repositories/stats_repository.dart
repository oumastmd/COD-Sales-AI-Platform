import '../models/stats.dart';

/// « Coûts » and « Statistiques ».
abstract interface class StatsRepository {
  Stream<CostLedger> watchCosts();
  Stream<ShopStats> watchShopStats();
}
