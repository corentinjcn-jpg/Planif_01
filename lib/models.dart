import 'dart:typed_data';

enum PartyVisibility { private, public }

/// Comment une musique proposée entre dans la playlist.
/// direct    : ajoutée tout de suite
/// threshold : ajoutée automatiquement à partir de N votes "oui"
/// organizer : l'organisateur / les admins valident
enum PlaylistMode { direct, threshold, organizer }

/// Branché par AppState : renvoie le surnom que j'ai donné à un ami (ou null).
String? Function(String id)? friendNicknameOf;

class Member {
  Member({required this.id, required this.name, this.isAdmin = false});
  final String id;
  String name;
  bool isAdmin;

  /// Nom à afficher : le surnom que j'ai choisi pour cet ami, sinon son vrai nom.
  String get shownName {
    final n = friendNicknameOf?.call(id);
    return (n == null || n.isEmpty) ? name : n;
  }
}

class ChatMessage {
  ChatMessage({required this.authorId, required this.text, DateTime? at})
      : at = at ?? DateTime.now();
  final String authorId;
  final String text;
  final DateTime at;
}

class ChatThread {
  ChatThread({required this.id, required this.name});
  final String id;
  String name;
  final List<ChatMessage> messages = [];
}

class Track {
  const Track(this.title, this.artist, [this.popularity = 0, this.artwork, this.genre]);
  final String title;
  final String artist;
  final int popularity;

  /// URL de la pochette (petite, 100 px) quand elle vient de la recherche en ligne.
  final String? artwork;
  final String? genre;
  String get label => '$title — $artist';
  bool sameAs(Track o) =>
      title.toLowerCase() == o.title.toLowerCase() &&
      artist.toLowerCase() == o.artist.toLowerCase();
}

class Proposal {
  Proposal({required this.track, required this.proposedBy});
  final Track track;
  final String proposedBy;
  final Set<String> votes = {};
  bool accepted = false;

  /// Identifiant stable (identique sur tous les téléphones) : titre + artiste.
  String get key => stableId('${track.title.toLowerCase()}|${track.artist.toLowerCase()}');
}

/// Petit hash FNV-1a : même résultat sur tous les appareils (contrairement à hashCode).
String stableId(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h.toRadixString(36);
}

class ShoppingItem {
  ShoppingItem({required this.id, required this.name, required this.emoji, this.limit});
  final String id;
  String name;
  String emoji;

  /// Quantité maximale voulue par l'organisateur (null = pas de limite).
  int? limit;

  /// memberId -> quantité que cette personne ramène
  final Map<String, int> brought = {};

  int get total => brought.values.fold(0, (a, b) => a + b);
  bool get isFull => limit != null && total >= limit!;

  /// Ramène le total sous la limite (quand l'organisateur la baisse) en retirant
  /// d'abord à ceux qui ramènent le plus. Déterministe : le résultat est le même
  /// sur tous les téléphones. Retourne true si quelque chose a changé.
  bool trimToLimit() {
    final l = limit;
    if (l == null) return false;
    var extra = total - l;
    if (extra <= 0) return false;
    while (extra > 0 && brought.isNotEmpty) {
      final ids = brought.keys.toList()
        ..sort((a, b) {
          final c = brought[b]!.compareTo(brought[a]!);
          return c != 0 ? c : a.compareTo(b);
        });
      final k = ids.first;
      final left = brought[k]! - 1;
      if (left <= 0) {
        brought.remove(k);
      } else {
        brought[k] = left;
      }
      extra--;
    }
    return true;
  }
}

class Rating {
  const Rating(this.stars, this.comment);
  final int stars;
  final String comment;
}

class Party {
  Party({
    required this.id,
    required this.name,
    required this.date,
    required this.organizerId,
    required this.code,
    this.address = '',
    this.maxPeople,
    this.visibility = PartyVisibility.private,
    this.locationHidden = false,
    this.hiddenUntil,
    this.playlistMode = PlaylistMode.organizer,
    this.thresholdVotes = 5,
    this.playlistVisible = true,
    this.surprise = false,
    this.themeId = 0,
    this.photoCount = 0,
    this.archivedManual,
    this.coverPhotoIndex,
  });

  final String id;
  String name;
  DateTime date;
  final String organizerId;
  final String code;
  String address;

  /// Thème graphique de la soirée (0 à 4, voir theme/party_themes.dart). Purement visuel.
  int themeId;

  /// null = illimité
  int? maxPeople;
  PartyVisibility visibility;
  bool locationHidden;

  /// Fin du masquage de l'adresse (null = jusqu'à ce que l'organisateur l'enlève).
  DateTime? hiddenUntil;
  bool get isLocationHidden =>
      locationHidden && (hiddenUntil == null || DateTime.now().isBefore(hiddenUntil!));
  PlaylistMode playlistMode;
  int thresholdVotes;
  bool playlistVisible;
  bool surprise;

  /// Nombre de photos dans l'album de la soirée (démo)
  int photoCount;

  /// Nombre total de messages envoyés dans la soirée (compteur partagé : sert aux « non lus »).
  int chatCount = 0;

  /// Archivage PERSONNEL (v3.2) : chacun archive de son côté, sans effet sur les autres.
  /// null = automatique (7 jours après la soirée), true = archivée à la main par MOI,
  /// false = désarchivée à la main par MOI.
  bool? archivedManual;

  /// Index de la « photo phare » choisie dans l'album (null = pas choisie).
  int? coverPhotoIndex;

  /// Mode Firebase : miniature (≈ 6 Ko) de la photo phare / de la 1re photo.
  Uint8List? coverThumb;

  /// Mode Firebase : true quand les messages de la soirée ont déjà été supprimés
  /// (après archivage), pour ne pas recommencer.
  bool chatPurged = false;

  final List<Member> members = [];
  final Set<String> locationApproved = {};
  final Set<String> locationRequests = {};
  final List<ChatThread> threads = [];
  final List<Proposal> proposals = [];
  final List<ShoppingItem> items = [];
  final Map<String, Rating> ratings = {};

  bool get isPast => date.isBefore(DateTime.now());

  /// Terminée depuis plus d'une semaine : les messages sont nettoyés (pour tout le monde)
  /// afin d'économiser la base de données. Indépendant de l'archivage personnel.
  bool get isExpired => date.add(const Duration(days: 7)).isBefore(DateTime.now());

  /// Une soirée est archivée automatiquement une semaine après sa date,
  /// sauf choix contraire de l'utilisateur.
  bool get isArchived => archivedManual ?? isExpired;
  bool get isFull => maxPeople != null && members.length >= maxPeople!;
  bool isMember(String id) => members.any((m) => m.id == id);
  bool isOrganizer(String id) => id == organizerId;
  bool isAdmin(String id) =>
      id == organizerId || members.any((m) => m.id == id && m.isAdmin);
  bool canSeeLocation(String id) =>
      !isLocationHidden || isAdmin(id) || locationApproved.contains(id);

  String nameOf(String id) {
    for (final m in members) {
      if (m.id == id) return m.shownName;
    }
    return 'Ancien membre';
  }

  double? get averageRating {
    if (ratings.isEmpty) return null;
    final sum = ratings.values.fold<int>(0, (a, r) => a + r.stars);
    return sum / ratings.length;
  }
}
