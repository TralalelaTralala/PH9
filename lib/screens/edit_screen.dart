import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/password_entry.dart';
import '../services/password_storage_service.dart';
import '../widgets/generator_dialog.dart';
import '../widgets/strength_indicator.dart';

/// Створення / редагування запису.
class EditScreen extends StatefulWidget {
  final PasswordStorageService storage;
  final PasswordEntry? entry;
  const EditScreen({super.key, required this.storage, this.entry});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _service, _username, _password, _url, _notes, _tagInput;
  late PasswordCategory _category;
  late List<String> _tags;
  bool _obscure = true;

  bool get _isNew => widget.entry == null;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _service = TextEditingController(text: e?.serviceName);
    _username = TextEditingController(text: e?.username);
    _password = TextEditingController(text: e?.password);
    _url = TextEditingController(text: e?.url);
    _notes = TextEditingController(text: e?.notes);
    _tagInput = TextEditingController();
    _category = e?.category ?? PasswordCategory.other;
    _tags = [...?e?.tags];
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_service, _username, _password, _url, _notes, _tagInput]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addTag() {
    final t = _tagInput.text.trim();
    if (t.isNotEmpty && !_tags.contains(t)) setState(() => _tags.add(t));
    _tagInput.clear();
  }

  Future<void> _generate() async {
    final pwd = await showGeneratorDialog(context, selectable: true);
    if (pwd != null) {
      _password.text = pwd;
      setState(() => _obscure = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    _addTag();
    final now = DateTime.now();
    final pwd = _password.text;
    final strength = PasswordStorageService.checkStrength(pwd);

    final entry = _isNew
        ? PasswordEntry(
            id: const Uuid().v4(),
            serviceName: _service.text.trim(),
            username: _username.text.trim(),
            password: pwd,
            url: _url.text.trim(),
            notes: _notes.text.trim(),
            createdAt: now,
            lastModified: now,
            tags: _tags,
            category: _category,
            strength: strength,
          )
        : widget.entry!.copyWith(
            serviceName: _service.text.trim(),
            username: _username.text.trim(),
            password: pwd,
            url: _url.text.trim(),
            notes: _notes.text.trim(),
            lastModified: now,
            tags: _tags,
            category: _category,
            strength: strength,
          );

    await widget.storage.upsertEntry(entry);
    if (mounted) Navigator.pop(context);
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Обовʼязкове поле' : null;

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStorageService.checkStrength(_password.text);
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Новий запис' : 'Редагування'),
        actions: [IconButton(tooltip: 'Зберегти', icon: const Icon(Icons.save), onPressed: _save)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _service,
              validator: _required,
              decoration: const InputDecoration(
                  labelText: 'Назва сервісу *', prefixIcon: Icon(Icons.apps), border: OutlineInputBorder()),
            ),
            gap,
            DropdownButtonFormField<PasswordCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Категорія', border: OutlineInputBorder()),
              items: [
                for (final c in PasswordCategory.values)
                  DropdownMenuItem(
                    value: c,
                    child: Row(children: [Icon(c.icon, size: 20), const SizedBox(width: 8), Text(c.label)]),
                  ),
              ],
              onChanged: (v) => setState(() => _category = v!),
            ),
            gap,
            TextFormField(
              controller: _username,
              validator: _required,
              decoration: const InputDecoration(
                  labelText: 'Логін / email *', prefixIcon: Icon(Icons.person), border: OutlineInputBorder()),
            ),
            gap,
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              validator: _required,
              decoration: InputDecoration(
                labelText: 'Пароль *',
                prefixIcon: const Icon(Icons.password),
                border: const OutlineInputBorder(),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: _obscure ? 'Показати' : 'Сховати',
                      icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    IconButton(
                      tooltip: 'Згенерувати',
                      icon: const Icon(Icons.casino_outlined),
                      onPressed: _generate,
                    ),
                  ],
                ),
              ),
            ),
            if (_password.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              StrengthIndicator(strength: strength),
            ],
            gap,
            TextFormField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'URL', hintText: 'https://example.com',
                  prefixIcon: Icon(Icons.link), border: OutlineInputBorder()),
            ),
            gap,
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Нотатки', prefixIcon: Icon(Icons.notes), border: OutlineInputBorder()),
            ),
            gap,
            TextField(
              controller: _tagInput,
              onSubmitted: (_) => _addTag(),
              decoration: InputDecoration(
                labelText: 'Додати тег',
                prefixIcon: const Icon(Icons.label_outline),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(icon: const Icon(Icons.add), onPressed: _addTag),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in _tags)
                  InputChip(label: Text(t), onDeleted: () => setState(() => _tags.remove(t))),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(_isNew ? 'Додати' : 'Зберегти зміни'),
            ),
          ],
        ),
      ),
    );
  }
}
