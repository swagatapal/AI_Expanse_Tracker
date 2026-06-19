class AppUser {
  final String id;
  final String phone;
  final String name;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.phone,
    required this.name,
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as String,
      phone: map['phone'] as String,
      name: map['name'] as String? ?? '',
      createdAt: map['created_at'] is String
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'phone': phone,
        'name': name,
        'created_at': createdAt.toIso8601String(),
      };
}

/// Persisted locally via SharedPreferences.
class LocalSession {
  final String userId;
  final String phone;
  final String name;
  final String deviceId;

  const LocalSession({
    required this.userId,
    required this.phone,
    required this.name,
    required this.deviceId,
  });
}
