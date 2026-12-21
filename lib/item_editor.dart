import 'package:flutter/material.dart';
import 'catalog.dart';
import 'suggest_field.dart';
import 'theme/app_theme.dart';

typedef ItemDraft = ({String name, String emoji, int? limit});

List<Suggestion> itemSuggestions(String q, {Iterable<String> taken = const []}) {
  final t = taken.map(fold).toSet();
  return [
    for (final c in searchItems(q))
      if (!t.contains(fold(c.name))) Suggestion(c.name, leading: c.emoji, data: c),
  ];
}

/// Petit sélecteur − 5 + (quantités, nombre de personnes…).
class QtyStepper extends StatelessWidget {
  const QtyStepper(
      {super.key, required this.value, required this.onChanged, this.min = 1, this.max = 999});
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            color: AppColors.text,
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 44,
            child: Text('$value',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          ),
          IconButton(
            color: AppColors.text,
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

/// Fenêtre « article » : nom avec autocomplétion + limite (ou sans limite).
Future<ItemDraft?> showItemEditor(
  BuildContext context, {
  String title = 'Nouvel article',
  String confirmLabel = 'Ajouter',
  String name = '',
  String emoji = '🛒',
  int? limit = 5,
  List<String> taken = const [],
}) {
  return showModalBottomSheet<ItemDraft>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: _ItemEditor(
          title: title,
          confirmLabel: confirmLabel,
          name: name,
          emoji: emoji,
          limit: limit,
          taken: taken),
    ),
  );
}

class _ItemEditor extends StatefulWidget {
  const _ItemEditor({
    required this.title,
    required this.confirmLabel,
    required this.name,
    required this.emoji,
    required this.limit,
    required this.taken,
  });
  final String title;
  final String confirmLabel;
  final String name;
  final String emoji;
  final int? limit;
  final List<String> taken;

  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late final TextEditingController _name = TextEditingController(text: widget.name);
  late String _emoji = widget.emoji;
  late bool _noLimit = widget.limit == null;
  late int _limit = widget.limit ?? 5;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _picked(Suggestion s) {
    final c = s.data;
    if (c is CatalogItem) {
      setState(() {
        _emoji = c.emoji;
        if (!_touched && c.limit != null) _limit = c.limit!;
      });
    }
  }

  void _save() {
    final n = _name.text.trim();
    final c = findItem(n);
    Navigator.pop<ItemDraft>(
        context, (name: c?.name ?? n, emoji: c?.emoji ?? _emoji, limit: _noLimit ? null : _limit));
  }

  @override
  Widget build(BuildContext context) {
    final n = _name.text.trim();
    final dup = n.isNotEmpty && widget.taken.any((t) => fold(t) == fold(n));
    final ok = n.isNotEmpty && !dup;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            SuggestField(
              controller: _name,
              label: 'Article',
              hint: 'ex : Chips, Bières, Gâteau…',
              icon: Icons.shopping_basket_outlined,
              autofocus: widget.name.isEmpty,
              errorText: dup ? 'Déjà dans la liste' : null,
              suggest: (q) => itemSuggestions(q, taken: widget.taken),
              onPicked: _picked,
              onSubmitted: (_) {
                if (ok) _save();
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Text('Quantité à trouver')),
                if (!_noLimit)
                  QtyStepper(
                      value: _limit,
                      onChanged: (v) => setState(() {
                            _limit = v;
                            _touched = true;
                          })),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sans limite'),
              value: _noLimit,
              onChanged: (v) => setState(() => _noLimit = v),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: ok ? _save : null, child: Text(widget.confirmLabel)),
          ],
        ),
      ),
    );
  }
}
