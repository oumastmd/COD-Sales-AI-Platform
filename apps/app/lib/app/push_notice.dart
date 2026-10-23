import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formats.dart';
import '../data/streams.dart';
import '../l10n/app_localizations.dart';
import '../theme/cod_tokens.dart';
import '../ui/components/cod_push_banner.dart';
import '../ui/components/cod_toast.dart';
import 'app_state.dart';

/// A notification the phone would show (`push`), and what tapping it does.
@immutable
class PushNotice {
  const PushNotice({required this.kind, required this.title, required this.body, required this.onOpen});

  final CodPushKind kind;
  final String title;
  final String body;
  final VoidCallback onOpen;
}

/// The notification on screen, if any: it leaves after 5.6 s, or when tapped (which also follows it).
class PushController extends Notifier<PushNotice?> {
  Timer? _timer;

  static const _stay = Duration(milliseconds: 5600);

  @override
  PushNotice? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  /// Shows [notice], unless quiet hours keep it for the morning: a toast then says so.
  void announce(PushNotice notice) {
    if (ref.read(quietHoursActiveProvider)) {
      final l = lookupAppLocalizations(ref.read(localeProvider));
      final end = ref.read(settingsProvider).value?.quietEndHour ?? 8;
      ref.read(codToastProvider.notifier).show(CodToastData(l.toastPushHeld('${pad2(end)}:00')));
      return;
    }
    _timer?.cancel();
    state = notice;
    _timer = Timer(_stay, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    state = null;
  }

  void open() {
    final notice = state;
    dismiss();
    notice?.onOpen();
  }
}

final pushProvider = NotifierProvider<PushController, PushNotice?>(PushController.new);

/// Layer that shows the current notification above [child]: along the top of the screen on mobile, in the top end
/// corner (380 px wide) on desktop.
class CodPushHost extends ConsumerWidget {
  const CodPushHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(pushProvider);
    final desktop = context.isDesktop;
    return Stack(
      children: [
        child,
        if (notice != null)
          PositionedDirectional(
            start: desktop ? null : 10,
            end: desktop ? 24 : 10,
            top: desktop ? 20 : 10,
            width: desktop ? 380 : null,
            child: Material(
              type: MaterialType.transparency,
              child: CodPushBanner(
                key: ObjectKey(notice),
                kind: notice.kind,
                title: notice.title,
                body: notice.body,
                onTap: ref.read(pushProvider.notifier).open,
              ),
            ),
          ),
      ],
    );
  }
}
