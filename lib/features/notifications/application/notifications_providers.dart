import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/notifications/data/notifications_repository.dart';
import 'package:mafqud/features/notifications/domain/app_notification.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(),
);

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final uid = ref.watch(
    supabaseUserStreamProvider.select((s) => s.value?.id),
  );
  if (uid == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(notificationsRepositoryProvider).watchForUser(uid);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final items =
      ref.watch(notificationsProvider).value ?? const <AppNotification>[];
  return items.where((item) => !item.isRead).length;
});
