import '../../core/value_controller.dart';
import '../../data/models/escalation.dart';
import '../../l10n/app_localizations.dart';

/// The filters of « À traiter par un humain » (`HF`).
enum HumanFilter {
  all,
  complaint,
  exchange,
  productReturn;

  bool matches(HumanRequest request) => switch (this) {
    HumanFilter.all => true,
    HumanFilter.complaint => request.kind == HumanRequestKind.complaint,
    HumanFilter.exchange => request.kind == HumanRequestKind.exchange,
    HumanFilter.productReturn => request.kind == HumanRequestKind.productReturn,
  };

  String label(AppLocalizations l) => switch (this) {
    HumanFilter.all => l.convFilterAll,
    HumanFilter.complaint => l.humanFilterComplaints,
    HumanFilter.exchange => l.humanFilterExchanges,
    HumanFilter.productReturn => l.humanFilterReturns,
  };
}

final humanFilterProvider = valueProvider<HumanFilter>(HumanFilter.all);

/// The requests still to handle (`humanOpen`): the ones marked as handled leave the queue.
List<HumanRequest> openRequests(List<HumanRequest> requests) => [for (final r in requests) if (!r.done) r];
