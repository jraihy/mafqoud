import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/models/contact_request.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/data/contact_request_repository.dart';

final contactRequestRepositoryProvider = Provider<ContactRequestRepository>(
  (ref) => ContactRequestRepository(),
);

/// Riverpod provider streaming contact request status for a specific post and viewer.
final contactRequestStatusProvider = StreamProvider.family<ContactRequestStatus, String>(
  (ref, postId) {
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id ?? '';
    if (myUid.isEmpty) return Stream.value(ContactRequestStatus.none);
    return ref
        .watch(contactRequestRepositoryProvider)
        .watchRequestStatus(postId: postId, requesterUid: myUid);
  },
);

/// Riverpod provider streaming all contact requests for a post owned by the logged-in user.
final postContactRequestsProvider = StreamProvider.family<List<ContactRequest>, String>(
  (ref, postId) {
    return ref.watch(contactRequestRepositoryProvider).watchPostContactRequests(postId);
  },
);

class ContactRequestController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<bool> sendRequest({
    required String postId,
    required String ownerUid,
  }) async {
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) return false;
    state = const AsyncValue.loading();
    final repo = ref.read(contactRequestRepositoryProvider);
    final ok = await repo.sendContactRequest(
      postId: postId,
      ownerUid: ownerUid,
      requesterUid: myUid,
    );
    state = const AsyncValue.data(null);
    return ok;
  }

  Future<bool> updateStatus({
    required String requestId,
    required ContactRequestStatus status,
  }) async {
    state = const AsyncValue.loading();
    final repo = ref.read(contactRequestRepositoryProvider);
    final ok = await repo.updateRequestStatus(
      requestId: requestId,
      status: status,
    );
    state = const AsyncValue.data(null);
    return ok;
  }
}

final contactRequestControllerProvider =
    NotifierProvider<ContactRequestController, AsyncValue<void>>(
      ContactRequestController.new,
    );
