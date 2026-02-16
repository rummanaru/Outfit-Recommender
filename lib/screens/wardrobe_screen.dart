import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/clothing_item.dart';
import '../services/database_service.dart';

/// ──────────────────────────────────────────────
/// WardrobeScreen — manage your clothing items
/// ──────────────────────────────────────────────
/// Full CRUD: view, add, edit, delete items.
/// CS 125 component: INDEXED ITEMS (UI layer)
/// ──────────────────────────────────────────────

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  List<ClothingItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final db = Provider.of<DatabaseService>(context, listen: false);
    final items = await db.getAllItems();
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Wardrobe'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: () {
              // Simple toggle between name/type sort
              setState(() {
                _items.sort((a, b) => a.type.compareTo(b.type));
              });
            },
            tooltip: 'Sort by type',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? _buildEmptyState()
              : _buildList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.checkroom, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text('Your wardrobe is empty!'),
          const SizedBox(height: 8),
          const Text('Tap + to add your first item.'),
        ],
      ),
    );
  }

  Widget _buildList() {
    // Group items by type
    final grouped = <String, List<ClothingItem>>{};
    for (final item in _items) {
      grouped.putIfAbsent(item.type, () => []).add(item);
    }

    final typeOrder = ['top', 'bottom', 'jacket', 'shoes', 'accessory'];
    final sortedKeys = grouped.keys.toList()
      ..sort((a, b) =>
          typeOrder.indexOf(a).compareTo(typeOrder.indexOf(b)));

    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        for (final type in sortedKeys) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              '${type[0].toUpperCase()}${type.substring(1)}s',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ),
          ...grouped[type]!.map((item) => _buildItemTile(item)),
        ],
      ],
    );
  }

  Widget _buildItemTile(ClothingItem item) {
    return Dismissible(
      key: Key('item-${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) async {
        final db = Provider.of<DatabaseService>(context, listen: false);
        await db.deleteItem(item.id!);
        _loadItems();
      },
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple.shade100,
          child: Text(
            item.name[0],
            style: TextStyle(color: Colors.deepPurple.shade800),
          ),
        ),
        title: Text(item.name),
        subtitle: Text(
          '${item.color} · Formality ${item.formality}/5 · ${item.season}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showAddEditDialog(existing: item),
      ),
    );
  }

  /// Dialog for adding or editing a clothing item.
  void _showAddEditDialog({ClothingItem? existing}) {
    final isEditing = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    String type = existing?.type ?? 'top';
    String color = existing?.color ?? 'black';
    int formality = existing?.formality ?? 3;
    String season = existing?.season ?? 'all';

    final types = ['top', 'bottom', 'jacket', 'shoes', 'accessory'];
    final colors = [
      'black', 'white', 'blue', 'red', 'green',
      'gray', 'brown', 'beige', 'yellow',
    ];
    final seasons = ['all', 'spring', 'summer', 'fall', 'winter'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Edit Item' : 'Add Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    hintText: 'e.g. Blue Oxford Shirt',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: types
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => type = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: color,
                  decoration: const InputDecoration(labelText: 'Color'),
                  items: colors
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => color = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: season,
                  decoration: const InputDecoration(labelText: 'Season'),
                  items: seasons
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => season = v!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Formality: '),
                    Expanded(
                      child: Slider(
                        value: formality.toDouble(),
                        min: 1,
                        max: 5,
                        divisions: 4,
                        label: formality.toString(),
                        onChanged: (v) =>
                            setDialogState(() => formality = v.round()),
                      ),
                    ),
                    Text('$formality/5'),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final db =
                    Provider.of<DatabaseService>(context, listen: false);
                final item = ClothingItem(
                  id: existing?.id,
                  name: nameCtrl.text.trim(),
                  type: type,
                  color: color,
                  formality: formality,
                  season: season,
                );
                if (isEditing) {
                  await db.updateItem(item);
                } else {
                  await db.insertItem(item);
                }
                Navigator.pop(ctx);
                _loadItems();
              },
              child: Text(isEditing ? 'Save' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }
}
