import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/password_storage_service.dart';
import 'strength_indicator.dart';

/// Показує діалог генератора. Повертає обраний пароль (або null).
Future<String?> showGeneratorDialog(BuildContext context, {bool selectable = false}) {
  return showDialog<String>(
    context: context,
    builder: (_) => GeneratorDialog(selectable: selectable),
  );
}

class GeneratorDialog extends StatefulWidget {
  /// Якщо true - є кнопка «Використати», що повертає пароль.
  final bool selectable;
  const GeneratorDialog({super.key, this.selectable = false});

  @override
  State<GeneratorDialog> createState() => _GeneratorDialogState();
}

class _GeneratorDialogState extends State<GeneratorDialog> {
  double _length = 16;
  bool _lower = true, _upper = true, _numbers = true, _symbols = true;
  late String _password;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  void _generate() {
    _password = PasswordStorageService.generatePassword(
      length: _length.round(),
      lowercase: _lower,
      uppercase: _upper,
      numbers: _numbers,
      symbols: _symbols,
    );
  }

  void _update(VoidCallback fn) => setState(() {
        fn();
        _generate();
      });

  /// Не дозволяємо вимкнути всі групи.
  bool _canDisable(bool current) =>
      !current || [_lower, _upper, _numbers, _symbols].where((v) => v).length > 1;

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStorageService.checkStrength(_password);
    return AlertDialog(
      title: const Text('Генератор паролів'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  _password,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
                ),
              ),
              const SizedBox(height: 8),
              StrengthIndicator(strength: strength),
              const SizedBox(height: 12),
              Text('Довжина: ${_length.round()}'),
              Slider(
                value: _length,
                min: 8,
                max: 32,
                divisions: 24,
                label: '${_length.round()}',
                onChanged: (v) => _update(() => _length = v),
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('lowercase (a-z)'),
                value: _lower,
                onChanged: _canDisable(_lower) ? (v) => _update(() => _lower = v!) : null,
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('UPPERCASE (A-Z)'),
                value: _upper,
                onChanged: _canDisable(_upper) ? (v) => _update(() => _upper = v!) : null,
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Цифри (0-9)'),
                value: _numbers,
                onChanged: _canDisable(_numbers) ? (v) => _update(() => _numbers = v!) : null,
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Символи (!@#\$...)'),
                value: _symbols,
                onChanged: _canDisable(_symbols) ? (v) => _update(() => _symbols = v!) : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Згенерувати ще',
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(_generate),
        ),
        IconButton(
          tooltip: 'Копіювати',
          icon: const Icon(Icons.copy),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: _password));
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Пароль скопійовано')));
          },
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрити')),
        if (widget.selectable)
          FilledButton(
            onPressed: () => Navigator.pop(context, _password),
            child: const Text('Використати'),
          ),
      ],
    );
  }
}
