import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud/cloud.dart';
import 'cloud/party_codec.dart';
import 'config.dart';
import 'models.dart';
import 'notifications.dart';

/// État global de l'appli.
///
/// - kUseFirebase = false : tout est en mémoire (démo, rien n'est sauvegardé).
/// - kUseFirebase = true  : les soirées sont synchronisées avec Firestore
///   (voir cloud/cloud.dart). L'interface continue de lire cet objet.
final AppState appState = AppState();

class AppState extends ChangeNotifier {
  AppState() {
    friendNicknameOf = (id) => _friends[id];
    if (kDemoData) _seed();
  }

  /// Moi. En mode Firebase, l'id devient l'identifiant de connexion anonyme.
  Member me = Member(id: 'me', name: 'Moi');
  final List<Party> parties = [];
  int _seq = 0;
  final _rng = Random();

  // Réglages de confidentialité du profil
  bool showPartyCount = true;
  bool showBrought = true;
  bool showRatings = true;

  /// Identifiant unique (aussi entre téléphones différents).
  String nextId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rng.nextInt(1 << 16).toRadixString(36)}${_seq++}';

  String _newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(6, (_) => chars[_rng.nextInt(chars.length)]).join();
  }

  List<Party> get myParties {
    final l = parties.where((p) => p.isMember(me.id)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return l;
  }

  /// Soirées affichées sur l'accueil (non archivées).
  List<Party> get homeParties => myParties.where((p) => !p.isArchived).toList();

  /// Soirées archivées, les plus récentes d'abord.
  List<Party> get archivedParties =>
      myParties.where((p) => p.isArchived).toList()..sort((a, b) => b.date.compareTo(a.date));

  /// Archive la soirée POUR MOI uniquement (v3.2) : chaque participant archive de son côté,
  /// il n'a pas besoin d'être organisateur et les autres ne voient aucun changement.
  void archive(Party p) => _setArchived(p, true);

  /// Désarchive la soirée pour moi uniquement.
  void unarchive(Party p) => _setArchived(p, false);

  void _setArchived(Party p, bool value) {
    p.archivedManual = value;
    cloud?.setArchived(p.id, value).catchError((Object e) => debugPrint('archive : $e'));
    notifyListeners();
  }

  void setCover(Party p, int? index) {
    p.coverPhotoIndex = index;
    _notify();
  }

  /// Mode Firebase : choisit la photo phare (miniature de ≈ 6 Ko).
  void setCoverThumb(Party p, Uint8List? thumb) {
    p.coverThumb = thumb;
    cloud?.setCover(p.id, thumb).catchError((Object e) => debugPrint('cover: $e'));
    notifyListeners();
  }

  // ---------- Amis (ajoutés à la main) ----------

  /// id de l'ami -> surnom ('' = pas de surnom). Gardé sur l'appareil.
  final Map<String, String> _friends = {};

  bool isFriend(String id) => _friends.containsKey(id);

  /// Surnom donné à cet ami ('' s'il n'en a pas).
  String nicknameOf(String id) => _friends[id] ?? '';

  void addFriend(String id) {
    if (id == me.id || _friends.containsKey(id)) return;
    _friends[id] = '';
    _saveFriends();
    notifyListeners();
  }

  void removeFriend(String id) {
    if (_friends.remove(id) == null) return;
    _saveFriends();
    notifyListeners();
  }

  /// Renomme un ami (partout : chat, participants…). Vide = nom d'origine.
  void renameFriend(String id, String nickname) {
    if (!_friends.containsKey(id)) return;
    _friends[id] = nickname.trim();
    _saveFriends();
    notifyListeners();
  }

  String get _friendsKey => 'friends_${me.id}';

  /// Recharge les amis du compte courant (appelé au démarrage et à la connexion).
  Future<void> loadFriends() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_friendsKey);
      _friends.clear();
      if (raw != null) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        m.forEach((k, v) => _friends[k] = (v as String?) ?? '');
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Amis : $e');
    }
  }

  Future<void> _saveFriends() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_friendsKey, jsonEncode(_friends));
    } catch (e) {
      debugPrint('Amis : $e');
    }
  }

  /// Les membres de [p] que je connais déjà : amis ajoutés à la main, ou
  /// personnes déjà croisées dans une autre soirée.
  List<({Member member, int count})> knownFriendsIn(Party p) {
    final out = <({Member member, int count})>[];
    for (final m in p.members) {
      if (m.id == me.id) continue;
      final n = parties
          .where((q) => q.id != p.id && q.isMember(me.id) && q.isMember(m.id))
          .length;
      if (n > 0 || isFriend(m.id)) out.add((member: m, count: n));
    }
    out.sort((a, b) => b.count.compareTo(a.count));
    return out;
  }

  /// Je ramène (ou je ne ramène plus) cet article. false si l'article est complet.
  bool toggleBring(ShoppingItem it) {
    if ((it.brought[me.id] ?? 0) > 0) {
      it.brought.remove(me.id);
    } else {
      if (it.isFull) return false;
      it.brought[me.id] = 1;
    }
    _notify();
    return true;
  }

  /// Albums : mes soirées passées ou qui contiennent déjà des photos.
  List<Party> get albums =>
      myParties.where((p) => kUseFirebase || p.isPast || p.photoCount > 0).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  /// Les 3 amis avec qui j'ai partagé le plus de soirées.
  List<({Member member, int count})> get topFriends {
    final counts = <String, int>{};
    final byId = <String, Member>{};
    for (final p in myParties) {
      for (final m in p.members) {
        if (m.id == me.id) continue;
        counts[m.id] = (counts[m.id] ?? 0) + 1;
        byId[m.id] = m;
      }
    }
    final ids = counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return [for (final id in ids.take(3)) (member: byId[id]!, count: counts[id]!)];
  }

  List<Party> get discoverable => parties
      .where((p) => p.visibility == PartyVisibility.public && !p.isMember(me.id) && !p.isPast)
      .toList();

  void _notify() {
    notifyListeners();
    _scheduleSync();
  }

  // ---------- Synchronisation Firestore ----------

  StreamSubscription<List<PartyEvent>>? _sub;
  Timer? _syncTimer;

  /// partyId -> JSON de la dernière version envoyée / reçue (évite les envois inutiles).
  final Map<String, String> _known = {};
  final Set<String> _purging = {};

  StreamSubscription<dynamic>? _authSub;

  /// Connecté avec un compte Google (mode Firebase) ?
  bool get signedIn => cloud != null;

  /// E-mail du compte Google connecté ('' sinon).
  String get email => cloud?.email ?? '';

  /// Appelé une fois Firebase démarré (voir main.dart) : suit la connexion / déconnexion.
  void listenAuth() {
    _authSub?.cancel();
    _authSub = watchAuth((c) {
      if (c == null) {
        detachCloud();
      } else {
        attachCloud(c);
      }
    });
  }

  /// Un compte vient de se connecter : on charge SES soirées.
  void attachCloud(FirebaseCloud c) {
    _resetRemote();
    me = Member(id: c.uid, name: c.displayName.isEmpty ? 'Moi' : c.displayName);
    loadFriends();
    _sub = c.watchParties().listen(_onPartyEvents,
        onError: (Object e) => debugPrint('Firestore : $e'));
    notifyListeners();
  }

  /// Déconnexion : on oublie tout ce qui venait du compte précédent.
  void detachCloud() {
    cloud = null;
    if (kEnableNotifications) notifications.cancelAll().catchError((Object e) => debugPrint('notif : $e'));
    _resetRemote();
    me = Member(id: 'me', name: 'Moi');
    loadFriends();
    notifyListeners();
  }

  void _resetRemote() {
    _sub?.cancel();
    _sub = null;
    _syncTimer?.cancel();
    parties.clear();
    _known.clear();
    _purging.clear();
  }

  bool get needsName => kUseFirebase && cloud != null && me.name == 'Moi';

  void setMyName(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    me.name = n;
    for (final p in parties) {
      for (final m in p.members) {
        if (m.id == me.id) m.name = n;
      }
    }
    cloud?.setDisplayName(n).catchError((Object e) => debugPrint('name: $e'));
    _notify();
  }

  void _scheduleSync() {
    if (cloud == null) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 500), _syncNow);
  }

  /// Envoie à Firestore les soirées modifiées (une seule écriture groupée).
  void _syncNow() {
    final c = cloud;
    if (c == null) return;
    for (final p in parties.toList()) {
      final fields = encodeParty(p);
      final enc = jsonEncode(fields);
      final prev = _known[p.id];
      if (prev == enc) continue;
      if (prev == null) {
        // soirée créée ici : on la publie (seul l'organisateur peut la créer)
        if (p.organizerId != me.id || !p.isMember(me.id)) continue;
        _known[p.id] = enc;
        c.createParty(p.id, fields).catchError((Object e) {
          _known.remove(p.id);
          debugPrint('create : $e');
        });
      } else {
        _known[p.id] = enc;
        c.pushParty(p.id, fields).catchError((Object e) => debugPrint('push : $e'));
      }
    }
  }

  void _onPartyEvents(List<PartyEvent> events) {
    var changed = false;
    for (final e in events) {
      final idx = parties.indexWhere((p) => p.id == e.id);
      if (e.removed) {
        if (idx < 0) continue;
        final old = parties[idx];
        // une soirée publique reste visible dans « Découvrir » même si je la quitte
        final keep =
            e.fromPublic ? old.isMember(me.id) : old.visibility == PartyVisibility.public;
        if (!keep) {
          parties.removeAt(idx);
          _known.remove(e.id);
          changed = true;
        }
        continue;
      }
      late final Party p;
      if (idx < 0) {
        p = decodeParty(e.id, e.data, meId: me.id);
        parties.add(p);
      } else {
        p = parties[idx];
        // l'écho de NOTRE écriture ne doit pas écraser nos modifs en cours
        if (!e.pending) applyParty(p, e.data);
      }
      applyExtras(p, e.data, thumb: e.thumb, meId: me.id);
      if (idx < 0 || !e.pending) _known[e.id] = jsonEncode(encodeParty(p));
      changed = true;
      _purgeIfNeeded(p);
    }
    if (changed) {
      notifyListeners();
      _syncReminders();
    }
  }

  /// Rappels de soirée (inactif tant que kEnableNotifications = false).
  void _syncReminders() {
    if (!kEnableNotifications) return;
    notifications
        .syncPartyReminders(myParties, me.id)
        .catchError((Object e) => debugPrint('rappels : $e'));
  }

  /// Soirée terminée depuis plus de 7 jours : on efface les messages (pour économiser
  /// la base), une seule fois. Archiver à la main ne supprime plus rien.
  void _purgeIfNeeded(Party p) {
    final c = cloud;
    if (c == null || !p.isMember(me.id) || !p.isExpired || p.chatPurged) return;
    if (!_purging.add(p.id)) return;
    c.purgeChat(p).catchError((Object e) => debugPrint('purge : $e')).whenComplete(() {
      _purging.remove(p.id);
    });
  }

  // ---------- Soirées ----------

  Party createParty({
    required String name,
    required DateTime date,
    String address = '',
    int? maxPeople,
    PartyVisibility visibility = PartyVisibility.private,
    bool locationHidden = false,
    PlaylistMode playlistMode = PlaylistMode.organizer,
    int thresholdVotes = 5,
    bool playlistVisible = true,
    bool surprise = false,
  }) {
    final p = Party(
      id: nextId(),
      name: name,
      date: date,
      organizerId: me.id,
      code: _newCode(),
      address: address,
      maxPeople: maxPeople,
      visibility: visibility,
      locationHidden: locationHidden,
      playlistMode: playlistMode,
      thresholdVotes: thresholdVotes,
      playlistVisible: playlistVisible,
      surprise: surprise,
    );
    p.members.add(me);
    // Fils créés automatiquement avec chaque groupe
    p.threads.add(ChatThread(id: nextId(), name: 'Chat principal'));
    p.threads.add(ChatThread(id: nextId(), name: 'Musique'));
    parties.add(p);
    _notify();
    return p;
  }

  /// Retourne un message d'erreur, ou null si tout s'est bien passé.
  String? joinByCode(String raw) {
    final code = raw.trim().split('/').last.toUpperCase();
    if (code.isEmpty) return 'Entre un code.';
    final matches = parties.where((p) => p.code == code);
    if (matches.isEmpty) return 'Aucune soirée avec ce code.';
    return _join(matches.first);
  }

  String? joinPublic(Party p) => _join(p);

  // --- Versions Firebase (asynchrones) ---

  Future<String?> joinByCodeRemote(String raw) async {
    final c = cloud;
    if (c == null) return joinByCode(raw);
    final code = raw.trim().split('/').last.toUpperCase();
    if (code.isEmpty) return 'Entre un code.';
    final known = parties.where((p) => p.code == code && p.isMember(me.id));
    if (known.isNotEmpty) return 'Tu fais déjà partie de cette soirée.';
    return _afterJoin(await c.joinByCode(code, me));
  }

  Future<String?> joinPublicRemote(Party p) async {
    final c = cloud;
    if (c == null) return joinPublic(p);
    if (p.isMember(me.id)) return 'Tu fais déjà partie de cette soirée.';
    return _afterJoin(await c.joinParty(p.id, me));
  }

  String? _afterJoin(({String? error, PartyEvent? event}) r) {
    if (r.error != null) return r.error;
    _onPartyEvents([r.event!]);
    return null;
  }

  /// Suppression définitive (organisateur) : soirée, messages ET photos.
  Future<void> deleteParty(Party p) async {
    parties.remove(p);
    _known.remove(p.id);
    notifyListeners();
    final c = cloud;
    if (c == null) return;
    try {
      await c.deleteParty(p);
    } catch (e) {
      debugPrint('delete : $e'); // si ça échoue, la soirée réapparaîtra à la prochaine synchro
    }
  }

  String? _join(Party p) {
    if (p.isMember(me.id)) return 'Tu fais déjà partie de cette soirée.';
    if (p.isFull) return 'Cette soirée est complète.';
    p.members.add(me);
    _notify();
    return null;
  }

  void leave(Party p) {
    p.members.removeWhere((m) => m.id == me.id);
    for (final it in p.items) {
      it.brought.remove(me.id);
    }
    _notify();
  }

  void updateParty() => _notify();

  // ---------- Membres ----------

  void kick(Party p, Member m) {
    if (m.id == p.organizerId) return;
    p.members.removeWhere((x) => x.id == m.id);
    for (final it in p.items) {
      it.brought.remove(m.id);
    }
    _notify();
  }

  void toggleAdmin(Party p, Member m) {
    m.isAdmin = !m.isAdmin;
    _notify();
  }

  // ---------- Lieu ----------

  void requestLocation(Party p) {
    p.locationRequests.add(me.id);
    _notify();
  }

  void approveLocation(Party p, String memberId) {
    p.locationRequests.remove(memberId);
    p.locationApproved.add(memberId);
    _notify();
  }

  // ---------- Fils de discussion ----------

  ChatThread addThread(Party p, String name) {
    final t = ChatThread(id: nextId(), name: name);
    p.threads.add(t);
    _notify();
    return t;
  }

  void renameThread(ChatThread t, String name) {
    t.name = name;
    _notify();
  }

  void deleteThread(Party p, ChatThread t) {
    cloud?.deleteThreadMessages(p.id, t.id).catchError((Object e) => debugPrint('thread : $e'));
    p.threads.remove(t);
    _notify();
  }

  void sendMessage(Party p, ChatThread t, String text) {
    final msg = text.trim();
    if (msg.isEmpty) return;
    final c = cloud;
    if (c != null) {
      // Firebase : le message part dans Firestore, l'écran le reçoit en direct.
      c.sendMessage(p.id, t.id, msg).catchError((Object e) => debugPrint('message : $e'));
      return;
    }
    t.messages.add(ChatMessage(authorId: me.id, text: msg));
    _notify();
  }

  // ---------- Playlist ----------

  /// Retourne false si le titre est déjà dans la liste.
  bool proposeTrack(Party p, Track t) {
    if (p.proposals.any((x) => x.track.sameAs(t))) return false;
    final pr = Proposal(track: t, proposedBy: me.id);
    pr.votes.add(me.id);
    if (p.playlistMode == PlaylistMode.direct) pr.accepted = true;
    p.proposals.add(pr);
    _checkAuto(p, pr);
    _notify();
    return true;
  }

  void toggleVote(Party p, Proposal pr, String memberId) {
    if (!pr.votes.remove(memberId)) pr.votes.add(memberId);
    _checkAuto(p, pr);
    _notify();
  }

  void _checkAuto(Party p, Proposal pr) {
    if (p.playlistMode == PlaylistMode.threshold &&
        !pr.accepted &&
        pr.votes.length >= p.thresholdVotes) {
      pr.accepted = true;
    }
  }

  void setAccepted(Proposal pr, bool value) {
    pr.accepted = value;
    _notify();
  }

  void removeProposal(Party p, Proposal pr) {
    p.proposals.remove(pr);
    _notify();
  }

  /// Mode démo : un ami (au hasard) vote pour la première proposition en attente.
  bool simulateFriendVote(Party p) {
    final pending = p.proposals.where((x) => !x.accepted).toList();
    if (pending.isEmpty) return false;
    final pr = pending.first;
    final candidates =
        p.members.where((m) => m.id != me.id && !pr.votes.contains(m.id)).toList();
    if (candidates.isEmpty) return false;
    toggleVote(p, pr, candidates[_rng.nextInt(candidates.length)].id);
    return true;
  }

  // ---------- Liste de courses ----------

  void addItem(Party p, String name, String emoji, int? limit) {
    p.items.add(ShoppingItem(id: nextId(), name: name, emoji: emoji, limit: limit));
    _notify();
  }

  /// Modifie un article. Si la limite baisse en dessous de ce que les gens ont déjà
  /// annoncé, les quantités sont réduites pour rester dans la limite (bug « 6/2 » corrigé).
  void editItem(ShoppingItem it, {required String name, required String emoji, int? limit}) {
    it.name = name;
    it.emoji = emoji;
    it.limit = limit;
    it.trimToLimit();
    _notify();
  }

  void removeItem(Party p, ShoppingItem it) {
    p.items.remove(it);
    _notify();
  }

  /// delta = +1 / -1. Retourne false si la limite est atteinte.
  bool bring(ShoppingItem it, String memberId, int delta) {
    final current = it.brought[memberId] ?? 0;
    final next = current + delta;
    if (next < 0) return false;
    if (delta > 0 && it.isFull) return false;
    if (delta > 0 && it.limit != null && it.total + delta > it.limit!) return false;
    if (next == 0) {
      it.brought.remove(memberId);
    } else {
      it.brought[memberId] = next;
    }
    _notify();
    return true;
  }

  // ---------- Notes ----------

  void rate(Party p, int stars, String comment) {
    p.ratings[me.id] = Rating(stars, comment);
    _notify();
  }

  void setPrivacy({bool? count, bool? brought, bool? ratings}) {
    if (count != null) showPartyCount = count;
    if (brought != null) showBrought = brought;
    if (ratings != null) showRatings = ratings;
    _notify();
  }

  // ---------- Données de démo ----------

  void _seed() {
    final now = DateTime.now();
    final sam = Member(id: 'u_sam', name: 'Sam');
    final ines = Member(id: 'u_ines', name: 'Inès');
    final theo = Member(id: 'u_theo', name: 'Théo');
    final maya = Member(id: 'u_maya', name: 'Maya');
    final chloe = Member(id: 'u_chloe', name: 'Chloé');

    // 1) Soirée dont je suis l'organisateur (surprise)
    final p1 = Party(
      id: nextId(),
      name: 'Anniv surprise de Léa',
      date: DateTime(now.year, now.month, now.day, 21).add(const Duration(days: 10)),
      organizerId: me.id,
      code: 'LEA2026',
      address: '12 rue des Lilas',
      maxPeople: 20,
      surprise: true,
      locationHidden: true,
      playlistMode: PlaylistMode.threshold,
      thresholdVotes: 3,
    );
    p1.members.addAll([me, sam, ines, theo, maya]);
    final t1 = ChatThread(id: nextId(), name: 'Chat principal');
    t1.messages.addAll([
      ChatMessage(authorId: 'u_sam', text: 'Quelqu\'un a une idée pour la déco ?'),
      ChatMessage(authorId: 'u_ines', text: 'Ballons + guirlandes, je m\'en occupe 🎈'),
    ]);
    final t2 = ChatThread(id: nextId(), name: 'Chat cadeaux');
    t2.messages.add(ChatMessage(authorId: 'u_theo', text: 'On fait une cagnotte ?'));
    p1.threads.addAll([t1, t2, ChatThread(id: nextId(), name: 'Musique')]);
    p1.items.addAll([
      ShoppingItem(id: nextId(), name: 'Chips', emoji: '🥔', limit: 6)..brought['u_ines'] = 2,
      ShoppingItem(id: nextId(), name: 'Bières', emoji: '🍺', limit: 12)
        ..brought['u_sam'] = 6
        ..brought['u_theo'] = 6,
      ShoppingItem(id: nextId(), name: 'Boissons sans alcool', emoji: '🥤', limit: 6),
      ShoppingItem(id: nextId(), name: 'Gâteau', emoji: '🎂', limit: 1),
    ]);
    final pr1 = Proposal(track: const Track('One More Time', 'Daft Punk', 98), proposedBy: 'u_sam')
      ..votes.addAll(['u_sam', 'u_ines']);
    final pr2 = Proposal(track: const Track('Dancing Queen', 'ABBA', 95), proposedBy: 'u_maya')
      ..votes.addAll(['u_maya', 'u_theo', 'u_sam'])
      ..accepted = true;
    p1.proposals.addAll([pr1, pr2]);
    p1.locationRequests.add('u_sam');

    // 2) Soirée publique (« projet X ») que je peux rejoindre sans code
    final p2 = Party(
      id: nextId(),
      name: 'Projet X',
      date: DateTime(now.year, now.month, now.day, 22).add(const Duration(days: 5)),
      organizerId: 'u_maya',
      code: 'PRJX99',
      address: 'Parc de la Citadelle',
      visibility: PartyVisibility.public,
      locationHidden: true,
      playlistMode: PlaylistMode.direct,
    );
    p2.members.addAll([maya, theo, chloe]);
    p2.threads.addAll([
      ChatThread(id: nextId(), name: 'Chat principal'),
      ChatThread(id: nextId(), name: 'Musique'),
    ]);
    p2.items.add(ShoppingItem(id: nextId(), name: 'Glaçons', emoji: '🧊', limit: 10));

    // 3) Soirée privée où je peux entrer avec le code FETE24
    final p3 = Party(
      id: nextId(),
      name: 'Soirée jeux de société',
      date: DateTime(now.year, now.month, now.day, 20).add(const Duration(days: 3)),
      organizerId: 'u_theo',
      code: 'FETE24',
      address: '5 allée des Tilleuls',
      maxPeople: 8,
    );
    p3.members.addAll([theo, sam]);
    p3.threads.add(ChatThread(id: nextId(), name: 'Chat principal'));

    // 4) Soirée passée (pour tester la notation)
    final p4 = Party(
      id: nextId(),
      name: 'Pot de départ de Chloé',
      date: DateTime(now.year, now.month, now.day, 19).subtract(const Duration(days: 3)),
      organizerId: 'u_chloe',
      code: 'CHLO77',
      address: 'Le Comptoir, centre-ville',
    );
    p4.members.addAll([chloe, me, sam]);
    p4.threads.add(ChatThread(id: nextId(), name: 'Chat principal'));
    p4.items.add(
        ShoppingItem(id: nextId(), name: 'Chips', emoji: '🥔', limit: 4)..brought['me'] = 2);

    p4.photoCount = 24;

    // 5) Autre soirée passée avec album
    final p5 = Party(
      id: nextId(),
      name: 'Nouvel an chez Sam',
      date: DateTime(now.year, now.month, now.day, 22).subtract(const Duration(days: 20)),
      organizerId: 'u_sam',
      code: 'NYE26',
      address: 'Chez Sam',
      photoCount: 58,
    );
    p5.members.addAll([sam, me, ines, maya]);
    p5.threads.add(ChatThread(id: nextId(), name: 'Chat principal'));

    p5.coverPhotoIndex = 7; // photo phare choisie
    p5.ratings['u_sam'] = const Rating(5, 'Mémorable !');
    p5.ratings['u_ines'] = const Rating(4, '');
    p5.ratings['me'] = const Rating(5, '');

    // 6) Soirée ancienne sans photo (carte avec icône dans l'archive)
    final p6 = Party(
      id: nextId(),
      name: 'Barbecue de fin d\'été',
      date: DateTime(now.year, now.month, now.day, 19).subtract(const Duration(days: 45)),
      organizerId: 'u_theo',
      code: 'BBQ45',
      address: 'Jardin de Théo',
    );
    p6.members.addAll([theo, me, sam]);
    p6.ratings['me'] = const Rating(4, 'Super ambiance');
    p6.ratings['u_sam'] = const Rating(4, '');

    // 7) Soirée ancienne avec photos mais sans photo phare (photo au hasard)
    final p7 = Party(
      id: nextId(),
      name: 'Soirée cinéma',
      date: DateTime(now.year, now.month, now.day, 20).subtract(const Duration(days: 70)),
      organizerId: 'u_maya',
      code: 'CINE70',
      address: 'Chez Maya',
      photoCount: 12,
    );
    p7.members.addAll([maya, me, theo, ines]);
    p7.ratings['u_maya'] = const Rating(3, '');

    parties.addAll([p1, p2, p3, p4, p5, p6, p7]);
  }
}
