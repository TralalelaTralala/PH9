import 'package:flutter_test/flutter_test.dart';
import 'package:password_manager/main.dart';
import 'package:password_manager/models/password_entry.dart';
import 'package:password_manager/services/password_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PasswordStorageService', () {
    late PasswordStorageService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = await PasswordStorageService.create();
    });

    test('base64 encode/decode', () {
      const s = 'Пароль!123';
      expect(PasswordStorageService.decode(PasswordStorageService.encode(s)), s);
      expect(PasswordStorageService.encode('abc'), 'YWJj');
    });

    test('master password SHA-256 verification', () async {
      expect(service.hasMasterPassword, isFalse);
      await service.setMasterPassword('secret1');
      expect(service.hasMasterPassword, isTrue);
      expect(service.masterPassword!.hashedPassword.length, 64);
      expect(service.verifyMasterPassword('secret1'), isTrue);
      expect(service.verifyMasterPassword('wrong'), isFalse);
    });

    test('generator respects length and options', () {
      for (var len = 8; len <= 32; len++) {
        final p = PasswordStorageService.generatePassword(length: len);
        expect(p.length, len);
        expect(p, matches(RegExp(r'[a-z]')));
        expect(p, matches(RegExp(r'[A-Z]')));
        expect(p, matches(RegExp(r'[0-9]')));
        expect(p, matches(RegExp(r'[^a-zA-Z0-9]')));
      }
      final digits = PasswordStorageService.generatePassword(
          length: 10, lowercase: false, uppercase: false, symbols: false);
      expect(digits, matches(RegExp(r'^[0-9]{10}$')));
      expect(PasswordStorageService.generatePassword(length: 100).length, 32);
    });

    test('strength 1..5', () {
      expect(PasswordStorageService.checkStrength('123'), 1);
      expect(PasswordStorageService.checkStrength('password'), 1);
      expect(PasswordStorageService.checkStrength('Password1'), 3);
      expect(PasswordStorageService.checkStrength('Abcdef!23456789xyz'), 5);
    });

    test('CRUD stores password as base64', () async {
      final now = DateTime.now();
      final e = PasswordEntry(
        id: '1',
        serviceName: 'GitHub',
        username: 'me',
        password: 'qwerty',
        createdAt: now,
        lastModified: now,
        tags: ['dev'],
        category: PasswordCategory.work,
        strength: 1,
      );
      await service.upsertEntry(e);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('password_entries'), contains('cXdlcnR5'));
      expect(prefs.getString('password_entries'), isNot(contains('"qwerty"')));

      var list = service.loadEntries();
      expect(list.single.password, 'qwerty');
      expect(list.single.category, PasswordCategory.work);

      await service.upsertEntry(e.copyWith(username: 'you'));
      list = service.loadEntries();
      expect(list.single.username, 'you');

      await service.deleteEntry('1');
      expect(service.loadEntries(), isEmpty);
    });
  });

  testWidgets('first launch shows master password setup', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await PasswordStorageService.create();
    await tester.pumpWidget(PasswordManagerApp(storage: storage));
    expect(find.text('Створіть майстер-пароль'), findsOneWidget);
    expect(find.text('Створити'), findsOneWidget);
  });
}
