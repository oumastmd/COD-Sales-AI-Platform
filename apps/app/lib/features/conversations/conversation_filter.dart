import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/conversation.dart';

/// Filters of the conversation list, in the prototype's order (`F`).
enum ConversationFilter {
  all,
  unread,
  waiting,
  toHandle,
  withOrder,
  seller,
  ai;

  bool matches(Conversation c) => switch (this) {
    all => true,
    unread => c.unread > 0,
    waiting => c.mode == ConversationMode.waiting,
    toHandle => c.mode == ConversationMode.toHandle,
    withOrder => c.orderId != null,
    seller => c.mode == ConversationMode.seller,
    ai => c.mode == ConversationMode.ai,
  };
}

class ConversationFilterController extends Notifier<ConversationFilter> {
  @override
  ConversationFilter build() => ConversationFilter.all;

  void set(ConversationFilter filter) => state = filter;
}

final conversationFilterProvider = NotifierProvider<ConversationFilterController, ConversationFilter>(ConversationFilterController.new);
