import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../config.dart';
import '../firebase_options.dart';
import '../models.dart';

/// Connexion Firebase (null tant que kUseFirebase = false ou que l'init a échoué).
FirebaseCloud? cloud;

/// Démarre Firebase (sans se connecter : la connexion Google se fait depuis le profil).
Future<void> initFirebase() =>
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

/// Suit l'état de connexion. Firebase mémorise le compte Google d'un lancement à l'autre :
/// au démarrage, [onChange] reçoit directement le compte déjà connecté (ou null).
StreamSubscription<User?> watchAuth(void Function(FirebaseCloud? c) onChange) {
  return FirebaseAuth.instance.authStateChanges().listen((u) {
    if (u == null) {
      cloud = null;
      onChange(null);
    } else {
      final c = FirebaseCloud._(FirebaseFirestore.instance, u);
      cloud = c;
      onChange(c);
    }
  });
}

/// Connexion avec un compte Google. Retourne un message d'erreur, ou null (réussi ou annulé).
Future<String?> signInWithGoogle() async {
  try {
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'}); // toujours proposer le choix du compte
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(provider);
    } else {
      await FirebaseAuth.instance.signInWithProvider(provider);
    }
    return null;
  } on FirebaseAuthException catch (e) {
    const cancelled = {
      'popup-closed-by-user',
      'cancelled-popup-request',
      'canceled',
      'web-context-canceled',
      'web-context-cancelled',
    };
    if (cancelled.contains(e.code)) return null;
    if (e.code == 'operation-not-allowed') {
      return 'Connexion Google non activée dans la console Firebase.';
    }
    return 'Connexion impossible (${e.code}).';
  } catch (e) {
    return 'Connexion impossible : $e';
  }
}

Future<void> signOutGoogle() => FirebaseAuth.instance.signOut();

/// Événement « une soirée a changé » venant de Firestore.
class PartyEvent {
  PartyEvent(this.id, this.data,
      {this.removed = false, this.pending = false, this.fromPublic = false, this.thumb});
  final String id;
  final Map<String, dynamic> data;
  final bool removed;

  /// true = c'est l'écho d'une écriture que NOUS venons de faire (pas encore confirmée).
  final bool pending;
  final bool fromPublic;
  final Uint8List? thumb;
}

/// Demande d'ami. Le document s'appelle `<expéditeur>_<destinataire>` : impossible d'en
/// créer deux pour la même paire dans le même sens. Les amis = demandes « acceptées ».
class FriendRequest {
  FriendRequest({
    required this.id,
    required this.from,
    required this.to,
    required this.fromName,
    required this.toName,
    required this.status,
    required this.at,
    this.answeredAt,
  });

  final String id;
  final String from;
  final String to;
  final String fromName;
  final String toName;

  /// 'pending' | 'accepted' | 'declined'
  final String status;

  /// Envoi (millisecondes) et réponse (millisecondes, null tant qu'il n'y en a pas).
  final int at;
  final int? answeredAt;

  bool get pending => status == 'pending';
  bool get accepted => status == 'accepted';
  bool get declined => status == 'declined';

  factory FriendRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    return FriendRequest(
      id: d.id,
      from: (m['from'] as String?) ?? '',
      to: (m['to'] as String?) ?? '',
      fromName: (m['fn'] as String?) ?? 'Quelqu\'un',
      toName: (m['tn'] as String?) ?? 'Quelqu\'un',
      status: (m['st'] as String?) ?? 'pending',
      at: (m['at'] as num?)?.toInt() ?? 0,
      answeredAt: (m['rat'] as num?)?.toInt(),
    );
  }
}

/// Invitation à une soirée envoyée à un ami. Document `<expéditeur>_<destinataire>_<soirée>`.
class PartyInvite {
  PartyInvite({
    required this.id,
    required this.from,
    required this.to,
    required this.fromName,
    required this.partyId,
    required this.partyName,
    required this.code,
    required this.at,
  });
  final String id;
  final String from;
  final String to;
  final String fromName;
  final String partyId;
  final String partyName;
  final String code;
  final int at;

  factory PartyInvite.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    return PartyInvite(
      id: d.id,
      from: (m['from'] as String?) ?? '',
      to: (m['to'] as String?) ?? '',
      fromName: (m['fn'] as String?) ?? 'Quelqu\'un',
      partyId: (m['pid'] as String?) ?? '',
      partyName: (m['pn'] as String?) ?? 'une soirée',
      code: (m['c'] as String?) ?? '',
      at: (m['at'] as num?)?.toInt() ?? 0,
    );
  }
}

class PhotoMeta {
  PhotoMeta({required this.id, required this.by, required this.at, required this.thumb});
  final String id;
  final String by;
  final DateTime at;
  final Uint8List thumb;
}

class FirebaseCloud {
  FirebaseCloud._(this._db, User user)
      : uid = user.uid,
        email = user.email ?? '',
        displayName = user.displayName ?? '';

  final FirebaseFirestore _db;
  final String uid;
  final String email;
  String displayName;

  DocumentReference<Map<String, dynamic>> _party(String pid) => _db.collection('parties').doc(pid);

  CollectionReference<Map<String, dynamic>> _msgs(String pid, String tid) =>
      _party(pid).collection('threads').doc(tid).collection('m');

  String newId() => _db.collection('_ids').doc().id;

  // ------------------------------------------------------------------
  //  Profil
  // ------------------------------------------------------------------

  Future<void> setDisplayName(String name) async {
    displayName = name;
    await FirebaseAuth.instance.currentUser?.updateDisplayName(name);
  }

  // ------------------------------------------------------------------
  //  Photo de profil : petite miniature (≈ 8 Ko) dans users/<uid>, visible des autres membres
  // ------------------------------------------------------------------

  Future<Map<String, dynamic>?> loadState() async =>
      (await _db.collection('users').doc(uid).collection('private').doc('state').get()).data();

  Future<void> saveState(Map<String, dynamic> m) =>
      _db.collection('users').doc(uid).collection('private').doc('state').set(m);

  Future<void> setProfilePhoto(Uint8List? bytes) => _db.collection('users').doc(uid).set({
        'ph': bytes == null ? FieldValue.delete() : Blob(bytes),
        'n': displayName,
      }, SetOptions(merge: true));

  Future<Uint8List?> fetchProfilePhoto(String id) async {
    final d = await _db.collection('users').doc(id).get();
    final b = d.data()?['ph'];
    return b is Blob ? b.bytes : null;
  }

  /// Quelques miniatures au hasard parmi les dernières photos d'une soirée (accueil › Album).
  Future<List<Uint8List>> randomPhotoThumbs(String pid, int n) async {
    final s = await _party(pid)
        .collection('photos')
        .orderBy('at', descending: true)
        .limit(12)
        .get();
    final all = <Uint8List>[
      for (final d in s.docs)
        if (d.data()['th'] is Blob) (d.data()['th'] as Blob).bytes,
    ]..shuffle();
    return all.take(n).toList();
  }

  // ------------------------------------------------------------------
  //  Amis : demandes envoyées / reçues (enregistrées sur le compte, pas sur l'appareil)
  // ------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>> get _requests => _db.collection('friendRequests');

  /// Toutes mes demandes : celles que j'ai reçues ET celles que j'ai envoyées.
  Stream<List<FriendRequest>> watchFriendRequests() {
    final ctrl = StreamController<List<FriendRequest>>();
    StreamSubscription<dynamic>? a;
    StreamSubscription<dynamic>? b;
    var received = <FriendRequest>[];
    var sent = <FriendRequest>[];
    void emit() => ctrl.add([...received, ...sent]);
    List<FriendRequest> convert(QuerySnapshot<Map<String, dynamic>> s) =>
        [for (final d in s.docs) FriendRequest.fromDoc(d)];

    ctrl.onListen = () {
      a = _requests.where('to', isEqualTo: uid).snapshots().listen((s) {
        received = convert(s);
        emit();
      }, onError: (Object e) => ctrl.addError(e));
      b = _requests.where('from', isEqualTo: uid).snapshots().listen((s) {
        sent = convert(s);
        emit();
      }, onError: (Object e) => ctrl.addError(e));
    };
    ctrl.onCancel = () async {
      await a?.cancel();
      await b?.cancel();
    };
    return ctrl.stream;
  }

  /// Envoie (ou renvoie, après un refus) une demande d'ami.
  Future<void> sendFriendRequest(String toId, String toName, String myName) =>
      _requests.doc('${uid}_$toId').set({
        'from': uid,
        'to': toId,
        'fn': myName,
        'tn': toName,
        'st': 'pending',
        'at': DateTime.now().millisecondsSinceEpoch,
      });

  /// Accepter ou refuser une demande reçue.
  Future<void> answerFriendRequest(String id, bool accept) => _requests.doc(id).update({
        'st': accept ? 'accepted' : 'declined',
        'rat': DateTime.now().millisecondsSinceEpoch,
      });

  /// Annuler une demande envoyée, ou retirer un ami (supprime la demande).
  Future<void> deleteFriendRequest(String id) => _requests.doc(id).delete();

  // ------------------------------------------------------------------
  //  Invitations à une soirée (envoyées à un ami, reçues dans les notifications)
  // ------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>> get _invites => _db.collection('partyInvites');

  /// Les invitations que j'ai reçues.
  Stream<List<PartyInvite>> watchPartyInvites() => _invites
      .where('to', isEqualTo: uid)
      .snapshots()
      .map((s) => [for (final d in s.docs) PartyInvite.fromDoc(d)]);

  Future<void> sendPartyInvite(String toId, Party p, String myName) =>
      _invites.doc('${uid}_${toId}_${p.id}').set({
        'from': uid,
        'to': toId,
        'fn': myName,
        'pid': p.id,
        'pn': p.name,
        'c': p.code,
        'at': DateTime.now().millisecondsSinceEpoch,
      });

  Future<void> deletePartyInvite(String id) => _invites.doc(id).delete();

  // ------------------------------------------------------------------
  //  Soirées
  // ------------------------------------------------------------------

  static PartyEvent _event(DocumentSnapshot<Map<String, dynamic>> d,
      {bool removed = false, bool fromPublic = false}) {
    final data = d.data() ?? <String, dynamic>{};
    final ct = data['ct'];
    return PartyEvent(
      d.id,
      data,
      removed: removed,
      pending: d.metadata.hasPendingWrites,
      fromPublic: fromPublic,
      thumb: ct is Blob ? ct.bytes : null,
    );
  }

  /// Mes soirées + les soirées publiques à découvrir (2 écouteurs).
  Stream<List<PartyEvent>> watchParties() {
    final ctrl = StreamController<List<PartyEvent>>();
    StreamSubscription<dynamic>? a;
    StreamSubscription<dynamic>? b;

    List<PartyEvent> convert(QuerySnapshot<Map<String, dynamic>> s, bool pub) => [
          for (final ch in s.docChanges)
            _event(ch.doc, removed: ch.type == DocumentChangeType.removed, fromPublic: pub),
        ];

    ctrl.onListen = () {
      a = _db
          .collection('parties')
          .where('mids', arrayContains: uid)
          .snapshots()
          .listen((s) => ctrl.add(convert(s, false)), onError: (Object e) => ctrl.addError(e));
      b = _db
          .collection('parties')
          .where('vis', isEqualTo: 1)
          .limit(30)
          .snapshots()
          .listen((s) => ctrl.add(convert(s, true)), onError: (Object e) => ctrl.addError(e));
    };
    ctrl.onCancel = () async {
      await a?.cancel();
      await b?.cancel();
    };
    return ctrl.stream;
  }

  /// Création : le document de la soirée + le « code » qui permet de la retrouver.
  Future<void> createParty(String pid, Map<String, dynamic> fields) async {
    final batch = _db.batch();
    batch.set(_party(pid), {...fields, 'pc': 0, 'pg': false, 'lc': 0});
    batch.set(_db.collection('codes').doc(fields['c'] as String), {'p': pid});
    await batch.commit();
  }

  /// Mise à jour des champs « légers » (remplace chaque champ de premier niveau).
  Future<void> pushParty(String pid, Map<String, dynamic> fields) =>
      _party(pid).update(fields);

  /// Rejoindre via un code. Retourne une erreur lisible, ou le document de la soirée.
  Future<({String? error, PartyEvent? event})> joinByCode(String code, Member me) async {
    final c = await _db.collection('codes').doc(code).get();
    if (!c.exists) return (error: 'Aucune soirée avec ce code.', event: null);
    return joinParty(c.data()!['p'] as String, me);
  }

  Future<({String? error, PartyEvent? event})> joinParty(String pid, Member me) async {
    final ref = _party(pid);
    try {
      await ref.update({
        'mids': FieldValue.arrayUnion([uid]),
        'mem.$uid': {'n': me.name, 'a': false},
      });
      final snap = await ref.get();
      final data = snap.data() ?? <String, dynamic>{};
      final mx = (data['mx'] as num?)?.toInt();
      final n = (data['mids'] as List?)?.length ?? 0;
      if (mx != null && n > mx) {
        // trop tard : la soirée est complète, on annule notre entrée
        await ref.update({
          'mids': FieldValue.arrayRemove([uid]),
          'mem.$uid': FieldValue.delete(),
        });
        return (error: 'Cette soirée est complète.', event: null);
      }
      return (error: null, event: _event(snap));
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'not-found') {
        return (error: 'Impossible de rejoindre cette soirée.', event: null);
      }
      return (error: 'Erreur réseau, réessaie.', event: null);
    }
  }

  // ------------------------------------------------------------------
  //  Chat : messages courts, derniers N seulement, supprimés à l'archivage
  // ------------------------------------------------------------------

  /// Les derniers messages du fil, du plus récent au plus ancien.
  Stream<List<ChatMessage>> messages(String pid, String tid) => _msgs(pid, tid)
      .orderBy('at', descending: true)
      .limit(kChatPageSize)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              ChatMessage(
                authorId: (d.data()['u'] as String?) ?? '',
                text: (d.data()['x'] as String?) ?? '',
                at: (d.data()['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
              ),
          ]);

  Future<void> sendMessage(String pid, String tid, String text) {
    final t = text.length > kMaxMessageChars ? text.substring(0, kMaxMessageChars) : text;
    // 3 champs seulement : auteur, texte, date serveur.
    // + un compteur sur la soirée : les autres savent qu'il y a du nouveau (messages non lus)
    final batch = _db.batch();
    batch.set(_msgs(pid, tid).doc(), {'u': uid, 'x': t, 'at': FieldValue.serverTimestamp()});
    batch.update(_party(pid), {'lc': FieldValue.increment(1)});
    return batch.commit();
  }

  Future<String> addVoice(String pid, Uint8List bytes) async {
    final d = _party(pid).collection('audio').doc();
    await d.set({'u': uid, 'd': Blob(bytes)});
    return d.id;
  }

  Future<Uint8List?> voice(String pid, String id) async {
    final b = (await _party(pid).collection('audio').doc(id).get()).data()?['d'];
    return b is Blob ? b.bytes : null;
  }

  Future<void> setTyping(String pid, String tid, bool on) {
    final d = _party(pid).collection('typing').doc(uid);
    return on ? d.set({'t': tid, 'at': DateTime.now().millisecondsSinceEpoch}) : d.delete();
  }

  Stream<List<String>> typing(String pid, String tid) =>
      _party(pid).collection('typing').snapshots().map((s) => [
            for (final d in s.docs)
              if (d.id != uid &&
                  d.data()['t'] == tid &&
                  DateTime.now().millisecondsSinceEpoch - (d.data()['at'] as num) < 30000)
                d.id
          ]);

  Future<void> _deleteAll(CollectionReference<Map<String, dynamic>> c) async {
    const chunk = 400; // limite Firestore : 500 opérations par lot
    while (true) {
      final s = await c.limit(chunk).get();
      if (s.docs.isEmpty) return;
      final batch = _db.batch();
      for (final d in s.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
      if (s.docs.length < chunk) return;
    }
  }

  Future<void> deleteThreadMessages(String pid, String tid) => _deleteAll(_msgs(pid, tid));

  /// Supprime TOUS les messages de la soirée (les photos ne sont pas touchées).
  Future<void> purgeChat(Party p) async {
    await _deleteAll(_party(p.id).collection('audio'));
    for (final t in p.threads) {
      await _deleteAll(_msgs(p.id, t.id));
    }
    await _party(p.id).update({'pg': true});
  }

  // ------------------------------------------------------------------
  //  Photos : 2 documents par photo (miniature + image complète).
  //  Elles sont CONSERVÉES quand la soirée est archivée.
  // ------------------------------------------------------------------

  Stream<List<PhotoMeta>> photos(String pid) => _party(pid)
      .collection('photos')
      .orderBy('at', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              if (d.data()['th'] is Blob)
                PhotoMeta(
                  id: d.id,
                  by: (d.data()['u'] as String?) ?? '',
                  at: (d.data()['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
                  thumb: (d.data()['th'] as Blob).bytes,
                ),
          ]);

  Future<void> addPhoto(Party p, Uint8List full, Uint8List thumb) async {
    final id = newId();
    final base = _party(p.id);
    final batch = _db.batch();
    batch.set(base.collection('photos').doc(id),
        {'u': uid, 'at': FieldValue.serverTimestamp(), 'th': Blob(thumb)});
    batch.set(base.collection('photoData').doc(id), {'b': Blob(full)});
    batch.update(base, {
      'pc': FieldValue.increment(1),
      // la 1re photo devient automatiquement la couverture
      if (p.coverThumb == null) 'ct': Blob(thumb),
    });
    await batch.commit();
  }

  final Map<String, Uint8List> _fullCache = {};

  Future<Uint8List?> photoFull(String pid, String id) async {
    final key = '$pid/$id';
    final hit = _fullCache[key];
    if (hit != null) return hit;
    final d = await _party(pid).collection('photoData').doc(id).get();
    final b = d.data()?['b'];
    if (b is! Blob) return null;
    if (_fullCache.length >= 12) _fullCache.remove(_fullCache.keys.first); // petit cache
    return _fullCache[key] = b.bytes;
  }

  Future<void> deletePhoto(String pid, String id) async {
    final base = _party(pid);
    final batch = _db.batch();
    batch.delete(base.collection('photos').doc(id));
    batch.delete(base.collection('photoData').doc(id));
    batch.update(base, {'pc': FieldValue.increment(-1)});
    await batch.commit();
    _fullCache.remove('$pid/$id');
  }

  /// Archivage PERSONNEL : n'écrit que MA case (`arb.<mon uid>`), donc aucun effet sur les autres.
  /// [value] null = retour à l'archivage automatique.
  Future<void> setArchived(String pid, bool? value) => _party(pid)
      .update({'arb.$uid': value == null ? FieldValue.delete() : value});

  Future<void> setCover(String pid, Uint8List? thumb) =>
      _party(pid).update({'ct': thumb == null ? FieldValue.delete() : Blob(thumb)});

  // ------------------------------------------------------------------
  //  Suppression complète (organisateur) : messages + photos + soirée + code
  // ------------------------------------------------------------------

  Future<void> deleteParty(Party p) async {
    for (final t in p.threads) {
      await _deleteAll(_msgs(p.id, t.id));
    }
    await _deleteAll(_party(p.id).collection('photos'));
    await _deleteAll(_party(p.id).collection('photoData'));
    await _deleteAll(_party(p.id).collection('audio'));
    await _db.collection('codes').doc(p.code).delete();
    await _party(p.id).delete();
  }
}
