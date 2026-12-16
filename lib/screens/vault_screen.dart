import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/password_entry.dart';
import '../services/password_storage_service.dart';
import '../widgets/generator_dialog.dart';
import '../widgets/strength_indicator.dart';
import 'details_screen.dart';
import 'edit_screen.dart';
import 'login_screen.dart';

enum StrengthFilter { all, weak, medium, strong }

extension on StrengthFilter {
  String get label => switch (this) {
        StrengthFilter.all => 'Будь-яка сила',
        StrengthFilter.weak => 'Слабкі (1-2)',
        StrengthFilter.medium => 'Середні (3)',
        StrengthFilter.strong => 'Надійні (4-5)',
      };

  bool matches(int s) => switch (this) {
        StrengthFilter.all => true,
        StrengthFilter.weak => s <= 2,
        StrengthFilter.medium => s == 3,
        StrengthFilter.strong => s >= 4,
      };
}

/// Сховище: список записів, пошук, фільтри, FAB.
class VaultScreen extends StatefulWidget {
  final PasswordStorageService storage;
  const VaultScreen({super.key, required this.storage});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  List<PasswordEntry> _entries = [];
  String _query = '';
  PasswordCategory? _category;
  StrengthFilter _strength = StrengthFilter.all;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() => _entries = widget.storage.loadEntries());

  List<PasswordEntry> get _filtered {
    final q = _query.trim().toLowerCase();
    return _entries.where((e) {
      if (_category != null && e.category != _category) return false;
      if (!_strength.matches(e.strength)) return false;
      if (q.isEmpty) return true;
      return e.serviceName.toLowerCase().contains(q) ||
          e.username.toLowerCase().contains(q) ||
          e.url.toLowerCase().contains(q) ||
          e.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  Future<void> _copyPassword(PasswordEntry e) async {
    await Clipboard.setData(ClipboardData(text: e.password));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Пароль «${e.serviceName}» скопійовано')));
  }

  Future<void> _open(PasswordEntry e) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DetailsScreen(storage: widget.storage, entryId: e.id),
    ));
    _reload();
  }

  Future<void> _add() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EditScreen(storage: widget.storage),
    ));
    _reload();
  }

  void _logout() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LoginScreen(storage: widget.storage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final weakCount = _entries.where((e) => e.strength <= 2).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мої паролі'),
        actions: [
          IconButton(
            tooltip: 'Генератор паролів',
            icon: const Icon(Icons.casino_outlined),
            onPressed: () => showGeneratorDialog(context),
          ),
          PopupMenuButton<StrengthFilter>(
            tooltip: 'Фільтр за силою',
            icon: Icon(Icons.filter_list,
                color: _strength == StrengthFilter.all ? null : Theme.of(context).colorScheme.primary),
            initialValue: _strength,
            onSelected: (v) => setState(() => _strength = v),
            itemBuilder: (_) => [
              for (final f in StrengthFilter.values)
                CheckedPopupMenuItem(value: f, checked: f == _strength, child: Text(f.label)),
            ],
          ),
          IconButton(tooltip: 'Заблокувати', icon: const Icon(Icons.lock), onPressed: _logout),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Пошук (сервіс, логін, URL, тег)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('Усі'),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                ),
                for (final c in PasswordCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: Icon(c.icon, size: 18),
                      label: Text(c.label),
                      selected: _category == c,
                      onSelected: (sel) => setState(() => _category = sel ? c : null),
                    ),
                  ),
              ],
            ),
          ),
          if (weakCount > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Слабких паролів: $weakCount з ${_entries.length}')),
                ],
              ),
            ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      _entries.isEmpty ? 'Записів поки немає.\nНатисніть +, щоб додати.' : 'Нічого не знайдено',
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final e = items[i];
                      return ListTile(
                        leading: CircleAvatar(child: Icon(e.category.icon)),
                        title: Text(e.serviceName),
                        subtitle: Text(e.username),
                        trailing: SizedBox(
                          width: 60,
                          child: StrengthIndicator(strength: e.strength, showLabel: false),
                        ),
                        onTap: () => _open(e),
                        onLongPress: () => _copyPassword(e),
                      );
                    },
                  ),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text('Довге натискання - копіювати пароль',
                style: TextStyle(fontSize: 11, color: Colors.grey)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Додати запис',
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
    );
  }
}
