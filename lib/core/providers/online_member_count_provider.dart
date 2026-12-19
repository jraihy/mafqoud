import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tracks authenticated users in a shared Realtime Presence channel.
/// This provider is watched by the authenticated app gate so the count remains
/// accurate for every signed-in user, not only while an admin is on screen.
final onlineMemberCountProvider = StreamProvider<int>((ref) {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return Stream<int>.value(0);

  final counts = StreamController<int>();
  // Emit immediately so the dashboard never remains in Riverpod's loading
  // state while Realtime is establishing the Presence channel.
  counts.add(0);
  final channel = client.channel(
    'mafqud-online-members',
    opts: RealtimeChannelConfig(key: user.id),
  );

  void publishCount([dynamic _]) {
    if (!counts.isClosed) counts.add(channel.presenceState().length);
  }

  channel
      .onPresenceSync(publishCount)
      .onPresenceJoin((_) => publishCount())
      .onPresenceLeave((_) => publishCount())
      .subscribe((status, error) async {
        if (status == RealtimeSubscribeStatus.subscribed) {
          await channel.track({
            'user_id': user.id,
            'online_at': DateTime.now().toUtc().toIso8601String(),
          });
        } else if (!counts.isClosed) {
          counts.addError(
            StateError('Realtime Presence subscription failed: $status${error == null ? '' : ' ($error)'}'),
          );
        }
      });

  ref.onDispose(() {
    unawaited(client.removeChannel(channel));
    unawaited(counts.close());
  });
  return counts.stream;
});
