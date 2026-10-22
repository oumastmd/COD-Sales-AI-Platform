import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/bidi.dart';
import '../../data/models/conversation.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import 'validation_actions.dart';
import 'validation_card.dart';
import 'validation_conversation.dart';
import 'validation_state.dart';

/// « Validation »: the orders the AI created, one at a time, to validate with one gesture.
/// On desktop the conversation sits beside the order.
class ValidationScreen extends ConsumerStatefulWidget {
  const ValidationScreen({super.key, this.orderId});

  /// From `/validation?order=1045`: the order to show first.
  final int? orderId;

  @override
  ConsumerState<ValidationScreen> createState() => _ValidationScreenState();
}

class _ValidationScreenState extends ConsumerState<ValidationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus());
  }

  @override
  void didUpdateWidget(ValidationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId) _focus();
  }

  void _focus() {
    if (mounted) ref.read(validationControllerProvider.notifier).focusOn(widget.orderId);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final queue = ref.watch(validationQueueProvider);
    final state = ref.watch(validationControllerProvider);
    final desktop = context.isDesktop;
    final top = queue.firstOrNull;
    final conversations = ref.watch(conversationsProvider).value ?? const <Conversation>[];
    final customer = ref.watch(customersByIdProvider)[top?.customerId];
    final conversation = conversations.where((x) => x.customerId == top?.customerId).firstOrNull;
    void openConversation() {
      if (conversation != null) context.openConversation(conversation.id);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navValidation,
          leading: CodIconButton(icon: CodIcons.close, semanticLabel: l.navClose, onPressed: context.goBack),
          actions: [if (queue.isNotEmpty) CodTag(label: context.ltr(l.validationLeft(queue.length)), tone: CodTagTone.warning)],
        ),
        Expanded(
          child: CodBody(
            child: top == null
                ? _AllDone(
                    onSeeOrders: () {
                      context.openTab(AppScreen.orders);
                    },
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: desktop ? 1040 : double.infinity),
                      child: desktop && customer != null
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _Stack(queue: queue, flying: state.flying == top.id, onOpenConversation: openConversation),
                                ),
                                const SizedBox(width: CodSpace.space6),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: CodSpace.space2),
                                    child: ValidationConversation(
                                      customer: customer,
                                      conversation: conversation,
                                      onOpen: conversation == null ? null : openConversation,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : _Stack(queue: queue, flying: state.flying == top.id, onOpenConversation: openConversation),
                    ),
                  ),
          ),
        ),
        if (top != null)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: desktop ? CodSpace.space8 : CodSpace.space4,
              vertical: desktop ? 14 : CodSpace.space3,
            ).copyWith(bottom: desktop ? 14 : CodSpace.space4),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Align(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: desktop ? 640 : double.infinity),
                child: _Actions(order: top),
              ),
            ),
          ),
      ],
    );
  }
}

/// The current order's card with the next ones peeking out behind it; it flies off when validated.
class _Stack extends StatelessWidget {
  const _Stack({required this.queue, required this.flying, required this.onOpenConversation});

  final List<Order> queue;
  final bool flying;
  final VoidCallback onOpenConversation;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final behind = queue.length - 1;
    Widget peek(double inset, double top, double opacity) => Positioned.directional(
      textDirection: Directionality.of(context),
      start: inset,
      end: inset,
      top: top,
      bottom: -top,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(CodSpace.radiusLg),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: CodSpace.space2, bottom: 24),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (behind > 1) peek(28, 20, 0.45),
          if (behind > 0) peek(14, 10, 0.7),
          _FlyAway(
            flying: flying,
            child: ValidationCard(key: ValueKey(queue.first.id), order: queue.first, onOpenConversation: onOpenConversation),
          ),
        ],
      ),
    );
  }
}

/// `fly`: the card slides off to the end, tilting 5°, and fades, in 380 ms.
class _FlyAway extends StatefulWidget {
  const _FlyAway({required this.flying, required this.child});

  final bool flying;
  final Widget child;

  @override
  State<_FlyAway> createState() => _FlyAwayState();
}

class _FlyAwayState extends State<_FlyAway> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: CodProto.flyAway);

  @override
  void didUpdateWidget(_FlyAway oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.flying && !oldWidget.flying) {
      _controller.forward();
    } else if (!widget.flying && oldWidget.flying) {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = CodMotion.easeExit.transform(_controller.value);
        return Opacity(
          opacity: 1 - t,
          child: FractionalTranslation(
            translation: Offset(1.15 * t * direction, 0),
            child: Transform.rotate(angle: 5 * math.pi / 180 * t * direction, child: child),
          ),
        );
      },
    );
  }
}

/// The big validate button, and the two ways out.
class _Actions extends ConsumerWidget {
  const _Actions({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        CodButton(
          label: l.validationCta,
          icon: CodIcons.check,
          size: CodButtonSize.large,
          minHeight: 60,
          onPressed: () => validateOrder(context, ref, order.id),
        ),
        const SizedBox(height: CodSpace.space2),
        Row(
          children: [
            Expanded(
              child: CodButton(
                label: l.validationLater,
                variant: CodButtonVariant.outline,
                onPressed: () => ref.read(validationControllerProvider.notifier).putOff(order.id),
              ),
            ),
            const SizedBox(width: CodSpace.space2),
            Expanded(
              child: CodButton(
                label: l.validationCancel,
                variant: CodButtonVariant.dangerGhost,
                horizontalPadding: CodSpace.space2,
                onPressed: () => cancelOrder(context, ref, order),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AllDone extends StatelessWidget {
  const _AllDone({required this.onSeeOrders});

  final VoidCallback onSeeOrders;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(CodSpace.space6, 80, CodSpace.space6, 40),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: c.successSoft, shape: BoxShape.circle),
              child: Center(child: CodIcon(CodIcons.check, size: 36, color: c.success)),
            ),
            const SizedBox(height: 10),
            Text(
              l.validationDoneTitle,
              textAlign: TextAlign.center,
              style: context.display(CodText.titleSm).copyWith(color: c.text),
            ),
            const SizedBox(height: 10),
            Text(
              l.validationDoneText,
              textAlign: TextAlign.center,
              style: CodText.body.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: 10),
            CodButton(label: l.validationSeeOrders, variant: CodButtonVariant.outline, onPressed: onSeeOrders),
          ],
        ),
      ),
    );
  }
}
