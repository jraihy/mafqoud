import 'package:cloud_firestore/cloud_firestore.dart';

/// Domain-level user model. Screens & controllers depend on this, never
/// on `firebase_auth.User` directly — keeps Firebase swappable and
/// keeps Firestore serialization in one place.
class AppUser {
  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    this.phone = '',
    this.photoUrl,
    this.createdAt,
    this.nearbyAlertsEnabled = false,
    this.notifyRadiusKm = 10,
    this.homeGeoPoint,
    this.isVerified = false,
    this.role = 'user',
    this.isSuperAdmin = false,
  });

  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String? photoUrl;
  final DateTime? createdAt;
  final bool nearbyAlertsEnabled;
  final int notifyRadiusKm;
  final GeoPoint? homeGeoPoint;
  /// Set only by trusted backend/admin code. A verified badge must never be
  /// inferred from merely having an account or a confirmed email address.
  final bool isVerified;
  final String role;
  final bool isSuperAdmin;

  bool get isSuperUser => isSuperAdmin || role == 'super_admin' || email.trim().toLowerCase() == 'm4ohamed@gmail.com';

  factory AppUser.fromFirestore(String uid, Map<String, dynamic> data) {
    final timestamp = data['createdAt'];
    final email = (data['email'] as String?)?.trim() ?? '';
    final role = (data['role'] as String?)?.trim() ?? 'user';
    final isSuper = (data['isSuperAdmin'] as bool?) ?? (role == 'super_admin' || email.toLowerCase() == 'm4ohamed@gmail.com');

    return AppUser(
      uid: uid,
      fullName: (data['fullName'] as String?)?.trim() ?? '',
      email: email,
      phone: (data['phone'] as String?)?.trim() ?? '',
      photoUrl: data['photoUrl'] as String?,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
      nearbyAlertsEnabled: data['nearbyAlertsEnabled'] as bool? ?? false,
      notifyRadiusKm: (data['notifyRadiusKm'] as num?)?.toInt() ?? 10,
      homeGeoPoint: data['homeGeoPoint'] as GeoPoint?,
      isVerified: data['isVerified'] as bool? ?? false,
      role: role,
      isSuperAdmin: isSuper,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      if (photoUrl != null) 'photoUrl': photoUrl,
      // Preserve the original registration timestamp on every update —
      // writing `serverTimestamp()` unconditionally here would silently
      // reset `createdAt` to "now" on every profile edit, since this
      // map is written with `SetOptions(merge: true)` from
      // `updateProfile()`, not just at registration.
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'nearbyAlertsEnabled': nearbyAlertsEnabled,
      'notifyRadiusKm': notifyRadiusKm,
      if (homeGeoPoint != null) 'homeGeoPoint': homeGeoPoint,
    };
  }

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? photoUrl,
    bool? nearbyAlertsEnabled,
    int? notifyRadiusKm,
    GeoPoint? homeGeoPoint,
    bool? isVerified,
    String? role,
    bool? isSuperAdmin,
  }) {
    return AppUser(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
      nearbyAlertsEnabled: nearbyAlertsEnabled ?? this.nearbyAlertsEnabled,
      notifyRadiusKm: notifyRadiusKm ?? this.notifyRadiusKm,
      homeGeoPoint: homeGeoPoint ?? this.homeGeoPoint,
      isVerified: isVerified ?? this.isVerified,
      role: role ?? this.role,
      isSuperAdmin: isSuperAdmin ?? this.isSuperAdmin,
    );
  }
}
