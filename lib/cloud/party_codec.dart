import 'dart:typed_data';
import '../models.dart';

/// Traduction Party <-> document Firestore.
///
/// Tout ce qui est « léger » d'une soirée tient dans UN SEUL document (quelques Ko) :
/// infos, membres, fils, courses, playlist, notes. Les noms de champs sont
/// volontairement courts pour économiser de la place (1 Gio gratuit).
/// Les messages et les photos, eux, vivent dans des sous-collections.

/// Champs synchronisés par l'appli. (`pc` = nb de photos, `ct` = miniature de couverture
/// et `pg` = chat purgé ont leur propre cycle de vie : voir [applyExtras].)
Map<String, dynamic> encodeParty(Party p) {
  final threads = <String, dynamic>{};
  for (var i = 0; i < p.threads.length; i++) {
    threads[p.threads[i].id] = {'n': p.threads[i].name, 'i': i};
  }
  final items = <String, dynamic>{};
  for (var i = 0; i < p.items.length; i++) {
    final it = p.items[i];
    final brought = <String, int>{};
    final ids = it.brought.keys.toList()..sort();
    for (final k in ids) {
      brought[k] = it.brought[k]!;
    }
    items[it.id] = {'n': it.name, 'e': it.emoji, 'l': it.limit, 'b': brought, 'i': i};
  }
  final props = <String, dynamic>{};
  for (var i = 0; i < p.proposals.length; i++) {
    final pr = p.proposals[i];
    props[pr.key] = {
      't': pr.track.title,
      'a': pr.track.artist,
      'u': pr.track.artwork,
      'by': pr.proposedBy,
      'v': (pr.votes.toList()..sort()),
      'ok': pr.accepted,
      'i': i,
    };
  }
  final ratings = <String, dynamic>{};
  final rids = p.ratings.keys.toList()..sort();
  for (final k in rids) {
    ratings[k] = {'s': p.ratings[k]!.stars, 'c': p.ratings[k]!.comment};
  }
  return {
    'n': p.name,
    'd': p.date.millisecondsSinceEpoch,
    'o': p.organizerId,
    'c': p.code,
    'a': p.address,
    'mx': p.maxPeople,
    'vis': p.visibility.index,
    'lh': p.locationHidden,
    'lu': p.hiddenUntil?.millisecondsSinceEpoch,
    'pm': p.playlistMode.index,
    'tv': p.thresholdVotes,
    'pv': p.playlistVisible,
    'su': p.surprise,
    'th': p.themeId,
    'mids': [for (final m in p.members) m.id],
    'mem': {
      for (final m in p.members) m.id: {'n': m.name, 'a': m.isAdmin}
    },
    'thr': threads,
    'it': items,
    'pr': props,
    'rt': ratings,
    'lq': (p.locationRequests.toList()..sort()),
    'la': (p.locationApproved.toList()..sort()),
  };
}

Party decodeParty(String id, Map<String, dynamic> m, {String meId = ''}) {
  final p = Party(
    id: id,
    name: (m['n'] as String?) ?? '',
    date: DateTime.fromMillisecondsSinceEpoch((m['d'] as num?)?.toInt() ?? 0),
    organizerId: (m['o'] as String?) ?? '',
    code: (m['c'] as String?) ?? '',
  );
  applyParty(p, m);
  applyExtras(p, m, meId: meId);
  return p;
}

List<MapEntry<String, Map<String, dynamic>>> _sorted(dynamic raw) {
  final out = <MapEntry<String, Map<String, dynamic>>>[];
  if (raw is Map) {
    raw.forEach((k, v) {
      if (v is Map) out.add(MapEntry(k as String, Map<String, dynamic>.from(v)));
    });
  }
  out.sort((a, b) => ((a.value['i'] as num?) ?? 0).compareTo((b.value['i'] as num?) ?? 0));
  return out;
}

/// Met à jour [p] (en gardant le même objet, pour que l'interface ne perde rien).
void applyParty(Party p, Map<String, dynamic> m) {
  p.name = (m['n'] as String?) ?? p.name;
  p.date = DateTime.fromMillisecondsSinceEpoch((m['d'] as num?)?.toInt() ?? p.date.millisecondsSinceEpoch);
  p.address = (m['a'] as String?) ?? '';
  p.maxPeople = (m['mx'] as num?)?.toInt();
  p.visibility = (m['vis'] == 1) ? PartyVisibility.public : PartyVisibility.private;
  p.locationHidden = m['lh'] == true;
  final lu = (m['lu'] as num?)?.toInt();
  p.hiddenUntil = lu == null ? null : DateTime.fromMillisecondsSinceEpoch(lu);
  final pm = (m['pm'] as num?)?.toInt() ?? PlaylistMode.organizer.index;
  p.playlistMode = PlaylistMode.values[pm.clamp(0, PlaylistMode.values.length - 1).toInt()];
  p.thresholdVotes = (m['tv'] as num?)?.toInt() ?? 5;
  p.playlistVisible = m['pv'] != false;
  p.surprise = m['su'] == true;
  p.themeId = (m['th'] as num?)?.toInt() ?? 0;

  // Membres (dans l'ordre de `mids`)
  final mem = (m['mem'] as Map?) ?? const {};
  p.members.clear();
  for (final id in (m['mids'] as List? ?? const [])) {
    final d = mem[id];
    final name = d is Map ? (d['n'] as String?) ?? 'Invité' : 'Invité';
    final admin = d is Map && d['a'] == true;
    p.members.add(Member(id: id as String, name: name, isAdmin: admin));
  }

  p.threads
    ..clear()
    ..addAll([for (final e in _sorted(m['thr'])) ChatThread(id: e.key, name: (e.value['n'] as String?) ?? 'Fil')]);

  p.items
    ..clear()
    ..addAll([
      for (final e in _sorted(m['it']))
        ShoppingItem(
          id: e.key,
          name: (e.value['n'] as String?) ?? '',
          emoji: (e.value['e'] as String?) ?? '🛒',
          limit: (e.value['l'] as num?)?.toInt(),
        )
          ..brought.addAll({
            for (final b in ((e.value['b'] as Map?) ?? const {}).entries)
              b.key as String: (b.value as num).toInt()
          })
          // sécurité : un total au-dessus de la limite (ancien bug) est ramené à la limite
          ..trimToLimit(),
    ]);

  p.proposals
    ..clear()
    ..addAll([
      for (final e in _sorted(m['pr']))
        Proposal(
          track: Track((e.value['t'] as String?) ?? '', (e.value['a'] as String?) ?? '', 0,
              e.value['u'] as String?),
          proposedBy: (e.value['by'] as String?) ?? '',
        )
          ..votes.addAll([for (final v in (e.value['v'] as List? ?? const [])) v as String])
          ..accepted = e.value['ok'] == true,
    ]);

  p.ratings.clear();
  ((m['rt'] as Map?) ?? const {}).forEach((k, v) {
    if (v is Map) {
      p.ratings[k as String] = Rating((v['s'] as num?)?.toInt() ?? 0, (v['c'] as String?) ?? '');
    }
  });

  p.locationRequests
    ..clear()
    ..addAll([for (final x in (m['lq'] as List? ?? const [])) x as String]);
  p.locationApproved
    ..clear()
    ..addAll([for (final x in (m['la'] as List? ?? const [])) x as String]);
}

/// Champs qui ont leur propre cycle de vie (jamais réécrits par la synchro générale).
/// [thumb] = octets de la miniature de couverture, déjà extraits du document.
void applyExtras(Party p, Map<String, dynamic> m, {Uint8List? thumb, String meId = ''}) {
  // `arb` = archivage personnel : { uidDeLaPersonne: true/false }
  final arb = m['arb'];
  p.archivedManual = arb is Map ? arb[meId] as bool? : null;
  p.photoCount = (m['pc'] as num?)?.toInt() ?? 0;
  p.chatCount = (m['lc'] as num?)?.toInt() ?? 0;
  p.chatPurged = m['pg'] == true;
  p.coverThumb = thumb;
}
