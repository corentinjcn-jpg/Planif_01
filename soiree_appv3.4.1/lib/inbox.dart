import 'cloud/cloud.dart';
import 'models.dart';

/// Ce qui apparaît dans l'onglet « notifications » (clic sur le logo en haut à gauche).
enum InboxKind {
  /// Quelqu'un me demande en ami (je peux accepter ou refuser).
  friendRequest,

  /// Quelqu'un a répondu à MA demande (acceptée ou refusée).
  friendAnswer,

  /// Un ami m'invite à une soirée (je peux rejoindre ou ignorer).
  partyInvite,

  /// Nouveaux messages dans une soirée : UNE seule ligne par soirée (pas une par personne).
  chat,
}

class InboxItem {
  const InboxItem({
    required this.id,
    required this.kind,
    required this.time,
    this.request,
    this.invite,
    this.party,
    this.unread = 0,
  });

  /// Identifiant stable : sert à savoir si la notification a déjà été vue / envoyée au téléphone.
  final String id;
  final InboxKind kind;
  final FriendRequest? request;
  final PartyInvite? invite;

  /// Pour [InboxKind.chat] : la soirée et le nombre de messages non lus.
  final Party? party;
  final int unread;

  /// Millisecondes depuis 1970.
  final int time;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(time);

  /// Titre et texte (aussi utilisés pour la notification sur le téléphone).
  String get title => switch (kind) {
        InboxKind.friendRequest => 'Demande d\'ami',
        InboxKind.friendAnswer =>
          request!.accepted ? 'Demande acceptée' : 'Demande refusée',
        InboxKind.partyInvite => 'Invitation à une soirée',
        InboxKind.chat => party!.name,
      };

  String get body => switch (kind) {
        InboxKind.friendRequest => '${request!.fromName} veut devenir ton ami(e).',
        InboxKind.friendAnswer => request!.accepted
            ? '${request!.toName} a accepté ta demande d\'ami.'
            : '${request!.toName} a refusé ta demande d\'ami.',
        InboxKind.partyInvite =>
          '${invite!.fromName} t\'invite à « ${invite!.partyName} ».',
        InboxKind.chat => unreadLabel(unread),
      };
}

/// « 1 nouveau message », « 4 nouveaux messages », « 9+ nouveaux messages ».
String unreadLabel(int n) =>
    n <= 1 ? '1 nouveau message' : '${n > 9 ? '9+' : n} nouveaux messages';
