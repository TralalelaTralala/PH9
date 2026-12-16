import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/password_entry.dart';
import '../services/password_storage_service.dart';
import '../widgets/strength_indicator.dart';
import 'edit_screen.dart';

/// Деталі запису: копіювання логіна/пароля, клікабельний URL, теги, сила.
class DetailsScreen extends StatefulWidget {
  final PasswordStorageService storage;
  final String entryId;
  const DetailsScreen({super.key, required this.storage, required this.entryId});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  PasswordEntry? _entry;
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final list = widget.storage.loadEntries().where((e) => e.id == widget.entryId);
    setState(() => _entry = list.isEmpty ? null : list.first);
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label скопійовано')));
  }

  Future<void> _openUrl(String url) async {
    var uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!uri.hasScheme) uri = Uri.parse('https://$url');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Не вдалося відкрити $url')));
    }
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EditScreen(storage: widget.storage, entry: _entry),
    ));
    _load();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити запис?'),
        content: Text('«${_entry!.serviceName}» буде видалено назавжди.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.storage.deleteEntry(widget.entryId);
      if (mounted) Navigator.pop(context);
    }
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final e = _entry;
    if (e == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Запис не знайдено')));
    }
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(e.serviceName),
        actions: [
          IconButton(tooltip: 'Редагувати', icon: const Icon(Icons.edit), onPressed: _edit),
          IconButton(tooltip: 'Видалити', icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              CircleAvatar(radius: 28, child: Icon(e.category.icon, size: 28)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.serviceName, style: theme.textTheme.titleLarge),
                    Text(e.category.label, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Логін'),
                  subtitle: Text(e.username),
                  trailing: IconButton(
                    tooltip: 'Копіювати логін',
                    icon: const Icon(Icons.copy),
                    onPressed: () => _copy('Логін', e.username),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.password),
                  title: const Text('Пароль'),
                  subtitle: Text(
                    _showPassword ? e.password : '•' * e.password.length.clamp(8, 16),
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: _showPassword ? 'Сховати' : 'Показати',
                        icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                      ),
                      IconButton(
                        tooltip: 'Копіювати пароль',
                        icon: const Icon(Icons.copy),
                        onPressed: () => _copy('Пароль', e.password),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: StrengthIndicator(strength: e.strength),
                ),
              ],
            ),
          ),
          if (e.url.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.link),
                title: const Text('URL'),
                subtitle: Text(
                  e.url,
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _openUrl(e.url),
              ),
            ),
          if (e.notes.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.notes),
                title: const Text('Нотатки'),
                subtitle: Text(e.notes),
              ),
            ),
          if (e.tags.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [Icon(Icons.label_outline), SizedBox(width: 8), Text('Теги')]),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final t in e.tags) Chip(label: Text(t))],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text('Створено: ${_fmt(e.createdAt)}', style: theme.textTheme.bodySmall),
          Text('Змінено: ${_fmt(e.lastModified)}', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
