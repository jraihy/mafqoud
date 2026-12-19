import 'package:mafqud/core/models/geo_point.dart';

/// Domain-level user model, independent of the authentication provider.
class AppUser {
  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    this.phone = '',
    this.profession = '',
    this.address = '',
    this.education = '',
    this.photoUrl,
    this.createdAt,
    this.nearbyAlertsEnabled = true,
    this.notifyRadiusKm = 10,
    this.homeGeoPoint,
    this.hidePhone = false,
    this.hideEmail = false,
    this.emailDigestEnabled = false,
    this.isVerified = false,
    this.role = 'user',
    this.isSuperAdmin = false,
    this.accountStatus = 'active',
    this.banReason = '',
    this.bannedAt,
    this.deletionScheduledAt,
  });

  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String profession;
  final String address;
  final String education;
  final String? photoUrl;
  final DateTime? createdAt;
  final bool nearbyAlertsEnabled;
  final int notifyRadiusKm;
  final GeoPoint? homeGeoPoint;
  final bool hidePhone;
  final bool hideEmail;
  final bool emailDigestEnabled;

  /// Set only by trusted backend/admin code. A verified badge must never be
  /// inferred from merely having an account or a confirmed email address.
  final bool isVerified;
  final String role;
  final bool isSuperAdmin;

  /// Server-managed account lifecycle status: 'active', 'banned_grace', or 'deleted'.
  final String accountStatus;
  final String banReason;
  final DateTime? bannedAt;
  final DateTime? deletionScheduledAt;

  bool get isSuperUser => isSuperAdmin || role == 'super_admin';

  bool get isPlatformAdmin => isSuperUser || role == 'admin';

  bool get isBannedGrace => accountStatus == 'banned_grace';

  int get daysUntilDeletion {
    final scheduled = deletionScheduledAt;
    if (scheduled == null) return 0;
    final diff = scheduled.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative || diff == Duration.zero) return 0;
    return (diff.inMicroseconds / Duration.microsecondsPerDay)
        .ceil()
        .clamp(0, 14);
  }

  factory AppUser.fromRow(Map<String, dynamic> data) {
    final email = (data['email'] as String?)?.trim() ?? '';
    final role = (data['role'] as String?)?.trim() ?? 'user';
    final isSuper =
        (data['is_super_admin'] as bool?) ?? (role == 'super_admin');
    final latitude = data['home_latitude'] as num?;
    final longitude = data['home_longitude'] as num?;
    final rawCreatedAt = data['created_at'];
    final rawAccountStatus = (data['account_status'] as String?)?.trim();
    final accountStatus = (rawAccountStatus == null || rawAccountStatus.isEmpty)
        ? 'active'
        : rawAccountStatus;
    final banReason = (data['ban_reason'] as String?)?.trim() ?? '';
    final rawBannedAt = data['banned_at'];
    final rawDeletionScheduledAt = data['deletion_scheduled_at'];

    return AppUser(
      uid: data['id'] as String,
      fullName: (data['full_name'] as String?)?.trim() ?? '',
      email: email,
      phone: (data['phone'] as String?)?.trim() ?? '',
      profession: (data['profession'] as String?)?.trim() ?? '',
      address: (data['address'] as String?)?.trim() ?? '',
      education: (data['education'] as String?)?.trim() ?? '',
      photoUrl: data['photo_url'] as String?,
      createdAt: rawCreatedAt is String ? DateTime.tryParse(rawCreatedAt) : null,
      nearbyAlertsEnabled: data['nearby_alerts_enabled'] as bool? ?? true,
      notifyRadiusKm: (data['notify_radius_km'] as num?)?.toInt() ?? 10,
      homeGeoPoint: latitude != null && longitude != null
          ? GeoPoint(latitude.toDouble(), longitude.toDouble())
          : null,
      hidePhone: data['hide_phone'] as bool? ?? false,
      hideEmail: data['hide_email'] as bool? ?? false,
      emailDigestEnabled: data['email_digest_enabled'] as bool? ?? false,
      isVerified: data['is_verified'] as bool? ?? false,
      role: role,
      isSuperAdmin: isSuper,
      accountStatus: accountStatus,
      banReason: banReason,
      bannedAt: rawBannedAt is String ? DateTime.tryParse(rawBannedAt) : null,
      deletionScheduledAt: rawDeletionScheduledAt is String
          ? DateTime.tryParse(rawDeletionScheduledAt)
          : null,
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': uid,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'profession': profession,
      'address': address,
      'education': education,
      if (photoUrl != null) 'photo_url': photoUrl,
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
      'nearby_alerts_enabled': nearbyAlertsEnabled,
      'notify_radius_km': notifyRadiusKm,
      if (homeGeoPoint != null) ...{
        'home_latitude': homeGeoPoint!.latitude,
        'home_longitude': homeGeoPoint!.longitude,
      },
      'hide_phone': hidePhone,
      'hide_email': hideEmail,
      'email_digest_enabled': emailDigestEnabled,
    };
  }

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? profession,
    String? address,
    String? education,
    String? photoUrl,
    bool? nearbyAlertsEnabled,
    int? notifyRadiusKm,
    GeoPoint? homeGeoPoint,
    bool? hidePhone,
    bool? hideEmail,
    bool? emailDigestEnabled,
    bool? isVerified,
    String? role,
    bool? isSuperAdmin,
    String? accountStatus,
    String? banReason,
    DateTime? bannedAt,
    DateTime? deletionScheduledAt,
  }) {
    return AppUser(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      profession: profession ?? this.profession,
      address: address ?? this.address,
      education: education ?? this.education,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
      nearbyAlertsEnabled: nearbyAlertsEnabled ?? this.nearbyAlertsEnabled,
      notifyRadiusKm: notifyRadiusKm ?? this.notifyRadiusKm,
      homeGeoPoint: homeGeoPoint ?? this.homeGeoPoint,
      hidePhone: hidePhone ?? this.hidePhone,
      hideEmail: hideEmail ?? this.hideEmail,
      emailDigestEnabled: emailDigestEnabled ?? this.emailDigestEnabled,
      isVerified: isVerified ?? this.isVerified,
      role: role ?? this.role,
      isSuperAdmin: isSuperAdmin ?? this.isSuperAdmin,
      accountStatus: accountStatus ?? this.accountStatus,
      banReason: banReason ?? this.banReason,
      bannedAt: bannedAt ?? this.bannedAt,
      deletionScheduledAt: deletionScheduledAt ?? this.deletionScheduledAt,
    );
  }
}
