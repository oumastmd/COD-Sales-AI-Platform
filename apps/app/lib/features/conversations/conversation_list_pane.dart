import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../core/clock.dart';
import '../../data/models/conversation.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_text_field.dart';
import 'conversation_filter.dart';
import 'conversation_row.dart';
import 'conversation_style.dart';
import 'conversations_state.dart';

extension ConversationFilterLabel on ConversationFilter {
  String label(AppLocalizations l) => switch (this) {
    ConversationFilter.all => l.convFilterAll,
    ConversationFilter.unread => l.convFilterUnread,
    ConversationFilter.waiting => l.convFilterQuestions,
    ConversationFilter.toHandle => l.convFilterToHandle,
    ConversationFilter.withOrder => l.convFilterWithOrder,
    ConversationFilter.seller => l.convFilterSeller,
    ConversationFilter.ai => l.convFilterAi,
  };
}

/// Left pane of « Conversations »: title and count, search, filters, and the list.
class ConversationListPane extends ConsumerWidget {
  const ConversationListPane({super.key, required this.selectedId});

  /// Highlighted on desktop, where the conversation sits beside the list.
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final conversations = ref.watch(conversationsProvider).value ?? const <Conversation>[];
    final customers = ref.watch(customersByIdProvider);
    final ads = ref.watch(adsByIdProvider);
    final orders = {for (final o in ref.watch(ordersProvider).value ?? const <Order>[]) o.id: o};
    final filter = ref.watch(conversationFilterProvider);
    final query = ref.watch(conversationSearchProvider).trim().toLowerCase();
    final display = ref.watch(listDisplayProvider);
    final paused = ref.watch(settingsProvider).value?.paused ?? false;
    final now = ref.watch(clockProvider);
    final desktop = context.isDesktop;

    final visible = [
      for (final conversation in conversations)
        if (filter.matches(conversation) &&
            (query.isEmpty ||
                (customers[conversation.customerId] != null &&
                    conversationSearchText(l, conversation, customers[conversation.customerId]!, ads).contains(query))))
          conversation,
    ];
    final margin = desktop ? CodSpace.space8 : CodSpace.space4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navConversations,
          showBack: false,
          actions: [Text(l.convCount(conversations.length), style: CodText.caption.copyWith(color: context.cod.textMuted))],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(CodSpace.space4, 0, CodSpace.space4, CodSpace.space1),
          child: CodTextField(
            semanticLabel: l.convSearchLabel,
            placeholder: l.convSearchPlaceholder,
            prefixIcon: CodIcons.search,
            keyboardType: TextInputType.text,
            onChanged: ref.read(conversationSearchProvider.notifier).set,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // 6 / 10 px around 36 px chips; ours are 44 px high with 4 px of touch area on each side.
          padding: EdgeInsets.fromLTRB(margin, 2, margin, 6),
          child: Row(
            children: [
              for (final f in ConversationFilter.values) ...[
                CodChip(
                  label: f.label(l),
                  count: conversations.where(f.matches).length,
                  selected: filter == f,
                  onTap: () => ref.read(conversationFilterProvider.notifier).set(f),
                ),
                const SizedBox(width: CodSpace.space2),
              ],
            ],
          ),
        ),
        Expanded(
          child: CodListStateView(
            display: display,
            isEmpty: visible.isEmpty,
            skeleton: const CodAvatarRowsSkeleton(),
            emptyIcon: CodIcons.conversation,
            emptyTitle: l.convEmptyTitle,
            emptyMessage: l.convEmptyHint,
            errorTitle: l.convLoadError,
            onRetry: () => ref.read(listDisplayProvider.notifier).set(ListDisplay.normal),
            child: ListView.builder(
              itemCount: visible.length,
              itemBuilder: (context, i) {
                final conversation = visible[i];
                final customer = customers[conversation.customerId];
                if (customer == null) return const SizedBox.shrink();
                return ConversationRow(
                  key: ValueKey(conversation.id),
                  conversation: conversation,
                  customer: customer,
                  ad: ads[conversation.adId],
                  order: orders[conversation.orderId],
                  now: now,
                  aiPaused: paused,
                  selected: desktop && conversation.id == selectedId,
                  onTap: () => context.openConversation(conversation.id),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
