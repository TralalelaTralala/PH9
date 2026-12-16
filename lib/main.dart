import 'package:flutter/material.dart';

import 'screens/login_screen.dart';
import 'services/password_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await PasswordStorageService.create();
  runApp(PasswordManagerApp(storage: storage));
}

class PasswordManagerApp extends StatelessWidget {
  final PasswordStorageService storage;
  const PasswordManagerApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Менеджер паролів',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: LoginScreen(storage: storage),
    );
  }
}
