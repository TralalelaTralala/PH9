/// Майстер-пароль: зберігається лише SHA-256 хеш.
class MasterPassword {
  final String hashedPassword;
  final DateTime createdAt;

  const MasterPassword({required this.hashedPassword, required this.createdAt});

  Map<String, dynamic> toJson() => {
        'hashedPassword': hashedPassword,
        'createdAt': createdAt.toIso8601String(),
      };

  factory MasterPassword.fromJson(Map<String, dynamic> json) => MasterPassword(
        hashedPassword: json['hashedPassword'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
