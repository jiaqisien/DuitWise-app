class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.baseCurrency,
    required this.timezone,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String baseCurrency;
  final String timezone;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
