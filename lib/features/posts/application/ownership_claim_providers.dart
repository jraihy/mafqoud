import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/models/ownership_claim.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/data/ownership_claim_repository.dart';

final ownershipClaimRepositoryProvider = Provider<OwnershipClaimRepository>(
  (ref) => OwnershipClaimRepository(),
);

/// Riverpod provider streaming claim status for a specific post and claimant.
final ownershipClaimStatusProvider = StreamProvider.family<OwnershipClaimStatus, String>(
  (ref, postId) {
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id ?? '';
    if (myUid.isEmpty) return Stream.value(OwnershipClaimStatus.none);
    return ref
        .watch(ownershipClaimRepositoryProvider)
        .watchClaimStatus(postId: postId, claimantUid: myUid);
  },
);

/// Riverpod provider streaming all claims for a post owned by the logged-in publisher.
final postClaimsProvider = StreamProvider.family<List<OwnershipClaim>, String>(
  (ref, postId) {
    return ref.watch(ownershipClaimRepositoryProvider).watchPostClaims(postId);
  },
);

/// Real-time stream of real verified success metrics (successful handovers count).
final realSuccessCountProvider = StreamProvider<int>((ref) {
  return ref.watch(ownershipClaimRepositoryProvider).watchRealSuccessCount();
});

class OwnershipClaimController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<bool> submitClaim({
    required String postId,
    required String ownerUid,
    String proofNote = '',
  }) async {
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) return false;
    state = const AsyncValue.loading();
    final repo = ref.read(ownershipClaimRepositoryProvider);
    final ok = await repo.submitClaim(
      postId: postId,
      ownerUid: ownerUid,
      claimantUid: myUid,
      proofNote: proofNote,
    );
    state = const AsyncValue.data(null);
    return ok;
  }

  Future<bool> approveAndHandover(OwnershipClaim claim) async {
    state = const AsyncValue.loading();
    final repo = ref.read(ownershipClaimRepositoryProvider);
    final ok = await repo.approveClaimAndHandover(claim);
    state = const AsyncValue.data(null);
    return ok;
  }

  Future<bool> rejectClaim(String claimId) async {
    state = const AsyncValue.loading();
    final repo = ref.read(ownershipClaimRepositoryProvider);
    final ok = await repo.rejectClaim(claimId);
    state = const AsyncValue.data(null);
    return ok;
  }
}

final ownershipClaimControllerProvider =
    NotifierProvider<OwnershipClaimController, AsyncValue<void>>(
      OwnershipClaimController.new,
    );
