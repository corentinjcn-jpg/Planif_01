import 'package:flutter/material.dart';
import '../app_state.dart';
import '../catalog.dart';
import '../item_editor.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../widgets.dart';

/// Liste de courses : une carte cliquable par article (nom, compteur
/// « total/limite »). Toucher une carte = « je le ramène » (+1).
class ShoppingTab extends StatelessWidget {
  const ShoppingTab({super.key, required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    final isAdmin = party.isAdmin(appState.me.id);
    final tt = Theme.of(context).textTheme;
    final taken = party.items.map((e) => fold(e.name)).toSet();
    final quick = popularItems.where((c) => !taken.contains(fold(c.name))).toList();
    final limited = party.items.where((i) => i.limit != null).toList();
    final got = limited.fold<int>(0, (a, i) => a + (i.total > i.limit! ? i.limit! : i.total));
    final want = limited.fold<int>(0, (a, i) => a + i.limit!);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
      children: [
        if (isAdmin)
          FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un article'),
            onPressed: () => _add(context),
          ),
        if (isAdmin && quick.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final c in quick)
                ActionChip(
                  label: Text('${c.emoji} ${c.name}'),
                  onPressed: () => appState.addItem(party, c.name, c.emoji, c.limit),
                ),
            ],
          ),
        ],
        if (want > 0) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text('Articles trouvés', style: tt.titleSmall)),
            Text('$got/$want', style: tt.titleSmall?.copyWith(color: Theme.of(context).colorScheme.tertiary)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: got / want,
              minHeight: 8,
              backgroundColor: AppColors.glassFillStrong,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          isAdmin
              ? 'Touche un article pour dire que tu le ramènes. « ⋯ » pour modifier la limite.'
              : 'Touche un article pour dire que tu le ramènes.',
          style: tt.bodySmall,
        ),
        const SizedBox(height: 10),
        if (party.items.isEmpty)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Text('La liste de courses est vide.', textAlign: TextAlign.center))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: party.items.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240,
              mainAxisExtent: 176,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (_, i) =>
                _ItemCard(party: party, item: party.items[i], isAdmin: isAdmin),
          ),
      ],
    );
  }

  Future<void> _add(BuildContext context) async {
    final d = await showItemEditor(context, taken: party.items.map((e) => e.name).toList());
    if (d == null) return;
    appState.addItem(party, d.name, d.emoji, d.limit);
  }
}

/// Boîte rouge translucide (modèle « liste de courses »).
class ShopBox extends StatelessWidget {
  const ShopBox({
    super.key,
    required this.child,
    this.on = false,
    this.dim = false,
    this.onTap,
    this.onLongPress,
  });
  final Widget child;
  final bool on;
  final bool dim;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(18);
    final pr = Theme.of(context).colorScheme.primary;
    return Opacity(
      opacity: dim ? 0.55 : 1,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: on ? pr.withValues(alpha: 0.35) : pr.withValues(alpha: 0.12),
          borderRadius: r,
          border: Border.all(
              color: on ? pr : pr.withValues(alpha: 0.4), width: on ? 1.4 : 1),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: r,
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(padding: const EdgeInsets.all(12), child: child),
          ),
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.party, required this.item, required this.isAdmin});
  final Party party;
  final ShoppingItem item;
  final bool isAdmin;

  void _plus(BuildContext context) {
    if (!appState.bring(item, appState.me.id, 1)) {
      snack(context, 'Limite atteinte pour « ${item.name} ».');
    }
  }

  Widget _round(IconData icon, VoidCallback onTap) => IconButton(
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
        iconSize: 22,
        color: AppColors.text,
        icon: Icon(icon),
        onPressed: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final me = appState.me.id;
    final mine = item.brought[me] ?? 0;
    final full = item.isFull;
    final tt = Theme.of(context).textTheme;
    final others = item.brought.entries
        .where((e) => e.key != me && e.value > 0)
        .map((e) => '${party.nameOf(e.key)} ×${e.value}')
        .join(', ');
    final count = item.limit == null ? '${item.total}' : '${item.total}/${item.limit}';

    return Stack(
      fit: StackFit.expand,
      children: [
        ShopBox(
          on: mine > 0,
          dim: full && mine == 0,
          onTap: () => _plus(context),
          onLongPress: isAdmin ? () => _adminMenu(context) : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(item.emoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(height: 2),
              Text(item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: tt.titleMedium?.copyWith(fontSize: 16)),
              const SizedBox(height: 2),
              Text(count,
                  style: tt.titleMedium?.copyWith(color: Theme.of(context).colorScheme.tertiary, fontSize: 18)),
              const SizedBox(height: 6),
              SizedBox(
                height: 32,
                child: Center(
                  child: mine > 0
                      ? Row(mainAxisSize: MainAxisSize.min, children: [
                          _round(Icons.remove_circle_outline,
                              () => appState.bring(item, me, -1)),
                          Text('Moi : $mine',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          _round(Icons.add_circle_outline, () => _plus(context)),
                        ])
                      : Text(full ? 'Complet ✅' : 'Touche pour ramener',
                          style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                ),
              ),
              if (others.isNotEmpty)
                Text(others,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: AppColors.muted)),
            ],
          ),
        ),
        if (isAdmin)
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              visualDensity: VisualDensity.compact,
              iconSize: 20,
              icon: const Icon(Icons.more_horiz),
              onPressed: () => _adminMenu(context),
            ),
          ),
      ],
    );
  }

  Future<void> _adminMenu(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Modifier (nom, limite)'),
                onTap: () => Navigator.pop(ctx, 'edit')),
            ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Supprimer l\'article'),
                onTap: () => Navigator.pop(ctx, 'delete')),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'delete') {
      appState.removeItem(party, item);
    } else if (action == 'edit') {
      final d = await showItemEditor(
        context,
        title: 'Modifier l\'article',
        confirmLabel: 'Enregistrer',
        name: item.name,
        emoji: item.emoji,
        limit: item.limit,
        taken: [for (final o in party.items) if (o != item) o.name],
      );
      if (d == null) return;
      appState.editItem(item, name: d.name, emoji: d.emoji, limit: d.limit);
    }
  }
}
