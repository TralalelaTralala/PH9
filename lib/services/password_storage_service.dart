import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/master_password.dart';
import '../models/password_entry.dart';

/// ⚠️ Навчальна версія: SharedPreferences + base64.
/// Base64 - це кодування, а НЕ шифрування. Для реального додатку
/// потрібно використовувати flutter_secure_storage.
class PasswordStorageService {
  static const _entriesKey = 'password_entries';
  static const _masterKey = 'master_password';

  final SharedPreferences _prefs;
  PasswordStorageService(this._prefs);

  static Future<PasswordStorageService> create() async =>
      PasswordStorageService(await SharedPreferences.getInstance());

  // ---------- Base64 ----------
  static String encode(String plain) => base64Encode(utf8.encode(plain));
  static String decode(String encoded) => utf8.decode(base64Decode(encoded));

  // ---------- Master password (SHA-256) ----------
  static String hash(String input) =>
      sha256.convert(utf8.encode(input)).toString();

  bool get hasMasterPassword => _prefs.containsKey(_masterKey);

  MasterPassword? get masterPassword {
    final raw = _prefs.getString(_masterKey);
    if (raw == null) return null;
    return MasterPassword.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> setMasterPassword(String password) async {
    final mp = MasterPassword(
      hashedPassword: hash(password),
      createdAt: DateTime.now(),
    );
    await _prefs.setString(_masterKey, jsonEncode(mp.toJson()));
  }

  /// Порівнює SHA-256 введеного пароля зі збереженим хешем.
  bool verifyMasterPassword(String password) {
    final mp = masterPassword;
    if (mp == null) return false;
    return mp.hashedPassword == hash(password);
  }

  /// Скидання: видаляє майстер-пароль і всі записи.
  Future<void> resetAll() async {
    await _prefs.remove(_masterKey);
    await _prefs.remove(_entriesKey);
  }

  // ---------- CRUD ----------
  List<PasswordEntry> loadEntries() {
    final raw = _prefs.getString(_entriesKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) {
      final entry = PasswordEntry.fromJson(e as Map<String, dynamic>);
      return entry.copyWith(password: decode(entry.password));
    }).toList()
      ..sort((a, b) => b.lastModified.compareTo(a.lastModified));
  }

  Future<void> _saveEntries(List<PasswordEntry> entries) async {
    final encoded = entries
        .map((e) => e.copyWith(password: encode(e.password)).toJson())
        .toList();
    await _prefs.setString(_entriesKey, jsonEncode(encoded));
  }

  Future<void> upsertEntry(PasswordEntry entry) async {
    final entries = loadEntries();
    final i = entries.indexWhere((e) => e.id == entry.id);
    if (i >= 0) {
      entries[i] = entry;
    } else {
      entries.add(entry);
    }
    await _saveEntries(entries);
  }

  Future<void> deleteEntry(String id) async {
    final entries = loadEntries()..removeWhere((e) => e.id == id);
    await _saveEntries(entries);
  }

  // ---------- Генератор ----------
  static const lowercaseChars = 'abcdefghijklmnopqrstuvwxyz';
  static const uppercaseChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const numberChars = '0123456789';
  static const symbolChars = '!@#\$%^&*()-_=+[]{};:,.<>?/';

  /// Генерує пароль довжиною 8..32. Гарантує хоча б один символ
  /// з кожної обраної групи.
  static String generatePassword({
    int length = 16,
    bool lowercase = true,
    bool uppercase = true,
    bool numbers = true,
    bool symbols = true,
  }) {
    length = length.clamp(8, 32);
    final groups = <String>[
      if (lowercase) lowercaseChars,
      if (uppercase) uppercaseChars,
      if (numbers) numberChars,
      if (symbols) symbolChars,
    ];
    if (groups.isEmpty) groups.add(lowercaseChars);

    final rnd = Random.secure();
    final all = groups.join();
    final chars = <String>[
      for (final g in groups) g[rnd.nextInt(g.length)],
      for (var i = groups.length; i < length; i++) all[rnd.nextInt(all.length)],
    ]..shuffle(rnd);
    return chars.join();
  }

  // ---------- Сила пароля ----------
  /// Оцінка 1..5 за довжиною та різноманіттям символів.
  static int checkStrength(String password) {
    if (password.isEmpty) return 1;
    var score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (password.length >= 16) score++;
    var variety = 0;
    if (RegExp(r'[a-z]').hasMatch(password)) variety++;
    if (RegExp(r'[A-Z]').hasMatch(password)) variety++;
    if (RegExp(r'[0-9]').hasMatch(password)) variety++;
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) variety++;
    score += variety;
    // score 0..7 -> 1..5
    if (password.length < 6) return 1;
    if (score <= 2) return 1;
    if (score <= 3) return 2;
    if (score <= 4) return 3;
    if (score <= 5) return 4;
    return 5;
  }

  static const strengthLabels = {
    1: 'Дуже слабкий',
    2: 'Слабкий',
    3: 'Середній',
    4: 'Надійний',
    5: 'Дуже надійний',
  };
}
