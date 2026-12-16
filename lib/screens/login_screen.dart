import 'package:flutter/material.dart';

import '../services/password_storage_service.dart';
import 'vault_screen.dart';

/// Екран входу. Якщо майстер-пароль ще не створено - режим реєстрації.
class LoginScreen extends StatefulWidget {
  final PasswordStorageService storage;
  const LoginScreen({super.key, required this.storage});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  bool get _isSetup => !widget.storage.hasMasterPassword;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pwd = _passwordCtrl.text;
    setState(() => _error = null);

    if (_isSetup) {
      if (pwd.length < 6) {
        setState(() => _error = 'Мінімум 6 символів');
        return;
      }
      if (pwd != _confirmCtrl.text) {
        setState(() => _error = 'Паролі не збігаються');
        return;
      }
      await widget.storage.setMasterPassword(pwd);
    } else if (!widget.storage.verifyMasterPassword(pwd)) {
      setState(() => _error = 'Невірний майстер-пароль');
      return;
    }

    if (!mounted) return;
    _passwordCtrl.clear();
    _confirmCtrl.clear();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => VaultScreen(storage: widget.storage)),
    );
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Скинути сховище?'),
        content: const Text(
            'Майстер-пароль і ВСІ збережені записи буде видалено. Дію не можна скасувати.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Скинути'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.storage.resetAll();
      setState(() => _error = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 80, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text('Менеджер паролів', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  _isSetup ? 'Створіть майстер-пароль' : 'Введіть майстер-пароль',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  autofocus: true,
                  onSubmitted: (_) => _isSetup ? null : _submit(),
                  decoration: InputDecoration(
                    labelText: 'Майстер-пароль',
                    prefixIcon: const Icon(Icons.key),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Показати' : 'Сховати',
                      icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (_isSetup) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: _obscure,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: 'Підтвердіть пароль',
                      prefixIcon: Icon(Icons.key_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: Icon(_isSetup ? Icons.check : Icons.login),
                    label: Text(_isSetup ? 'Створити' : 'Увійти'),
                  ),
                ),
                if (!_isSetup)
                  TextButton(onPressed: _reset, child: const Text('Забули пароль? Скинути')),
                const SizedBox(height: 16),
                Text(
                  '⚠️ Навчальна версія: SharedPreferences + base64',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
