class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.emailVerified,
    this.fullName = '',
    this.photoUrl,
  });

  final String id;
  final String email;
  final bool emailVerified;
  final String fullName;
  final String? photoUrl;
}
