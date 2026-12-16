import 'package:flutter/material.dart';

/// Категорії записів.
enum PasswordCategory {
  social('Соцмережі', Icons.people),
  email('Пошта', Icons.email),
  banking('Банкінг', Icons.account_balance),
  shopping('Покупки', Icons.shopping_cart),
  work('Робота', Icons.work),
  games('Ігри', Icons.sports_esports),
  other('Інше', Icons.folder);

  final String label;
  final IconData icon;
  const PasswordCategory(this.label, this.icon);

  static PasswordCategory fromName(String? name) => PasswordCategory.values
      .firstWhere((c) => c.name == name, orElse: () => PasswordCategory.other);
}

/// Запис у сховищі паролів.
class PasswordEntry {
  final String id;
  final String serviceName;
  final String username;
  final String password;
  final String url;
  final String notes;
  final DateTime createdAt;
  final DateTime lastModified;
  final List<String> tags;
  final PasswordCategory category;

  /// Сила пароля 1..5.
  final int strength;

  const PasswordEntry({
    required this.id,
    required this.serviceName,
    required this.username,
    required this.password,
    this.url = '',
    this.notes = '',
    required this.createdAt,
    required this.lastModified,
    this.tags = const [],
    this.category = PasswordCategory.other,
    required this.strength,
  });

  PasswordEntry copyWith({
    String? serviceName,
    String? username,
    String? password,
    String? url,
    String? notes,
    DateTime? lastModified,
    List<String>? tags,
    PasswordCategory? category,
    int? strength,
  }) {
    return PasswordEntry(
      id: id,
      serviceName: serviceName ?? this.serviceName,
      username: username ?? this.username,
      password: password ?? this.password,
      url: url ?? this.url,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      lastModified: lastModified ?? this.lastModified,
      tags: tags ?? this.tags,
      category: category ?? this.category,
      strength: strength ?? this.strength,
    );
  }

  /// [password] тут уже має бути закодований (base64) сервісом.
  Map<String, dynamic> toJson() => {
        'id': id,
        'serviceName': serviceName,
        'username': username,
        'password': password,
        'url': url,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'lastModified': lastModified.toIso8601String(),
        'tags': tags,
        'category': category.name,
        'strength': strength,
      };

  factory PasswordEntry.fromJson(Map<String, dynamic> json) => PasswordEntry(
        id: json['id'] as String,
        serviceName: json['serviceName'] as String? ?? '',
        username: json['username'] as String? ?? '',
        password: json['password'] as String? ?? '',
        url: json['url'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
        lastModified: DateTime.parse(json['lastModified'] as String),
        tags: (json['tags'] as List<dynamic>? ?? []).cast<String>(),
        category: PasswordCategory.fromName(json['category'] as String?),
        strength: (json['strength'] as num?)?.toInt() ?? 1,
      );
}
