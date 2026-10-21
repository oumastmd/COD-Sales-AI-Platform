import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/conversation.dart';
import 'models/escalation.dart';
import 'models/knowledge.dart';
import 'models/order.dart';
import 'models/product.dart';
import 'models/settings.dart';
import 'providers.dart';

/// The collections the screens watch. Each one follows its repository stream, so every change
/// (validation, answer, new message…) reaches all the screens at once.
final productsProvider = StreamProvider<List<Product>>((ref) => ref.watch(catalogRepositoryProvider).watchProducts());
final conversationsProvider = StreamProvider<List<Conversation>>((ref) => ref.watch(conversationRepositoryProvider).watchConversations());
final ordersProvider = StreamProvider<List<Order>>((ref) => ref.watch(orderRepositoryProvider).watchOrders());
final escalationsProvider = StreamProvider<List<Escalation>>((ref) => ref.watch(escalationRepositoryProvider).watchEscalations());
final humanRequestsProvider = StreamProvider<List<HumanRequest>>((ref) => ref.watch(escalationRepositoryProvider).watchHumanRequests());
final learnedProvider = StreamProvider<List<LearnedAnswer>>((ref) => ref.watch(knowledgeRepositoryProvider).watchLearned());
final settingsProvider = StreamProvider<AiSettings>((ref) => ref.watch(settingsRepositoryProvider).watchSettings());
