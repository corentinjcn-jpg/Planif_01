import 'package:flutter/material.dart';

/// Thème graphique d'une soirée : un style complet inspiré d'une image (couleurs ET formes :
/// nuages, vagues, courbes de niveau, losanges, flammes…) dessiné en vectoriel, avec ses propres
/// cartes et boutons. Rien n'est une photo : tout est redessiné pour rester lisible.
/// Purement visuel : aucun effet sur le reste (playlist, courses, droits…).
class PartyPalette {
  const PartyPalette({
    required this.id,
    required this.name,
    required this.base,
    required this.cardFill,
    required this.border,
    required this.cardRadius,
    required this.buttonRadius,
    required this.accent,
    required this.accentDeep,
    required this.accentText,
    required this.container,
    this.bgEdge = const Color(0xFF58021A),
    this.bgCenter = const Color(0xFF000000),
  });

  /// Numéro enregistré dans la soirée (champ `th`).
  final int id;
  final String name;

  /// Couleur de fond (le dessin du thème est peint par-dessus : voir theme_art.dart).
  final Color base;

  /// Fond des cartes, couleur de leur bordure et arrondi : chaque thème a sa personnalité.
  final Color cardFill;
  final Color border;
  final double cardRadius;

  /// Arrondi des boutons (999 = pilule, petit = plus carré).
  final double buttonRadius;

  /// Couleur principale (boutons, sélection, bulles de chat).
  final Color accent;
  final Color accentDeep;

  /// Version claire pour les textes / icônes sur fond sombre.
  final Color accentText;

  /// Fond des puces sélectionnées.
  final Color container;

  /// Dégradé de secours (thème d'origine de l'appli, sans image).
  final Color bgEdge;
  final Color bgCenter;
}

/// Les 8 thèmes. Le n° 0 (rouge & or) est celui des soirées créées avant la v3.4.
/// Un thème est facultatif : [kNoTheme] = le style de base de l'appli (aucun dessin ajouté).
/// « Pas de thème » : la soirée garde le style normal de l'application.
const int kNoTheme = -1;

const List<PartyPalette> kPartyThemes = [
  PartyPalette(
    id: 0,
    name: 'Rouge & or',
    base: Color(0xFF0A0506),
    cardFill: Color(0xB30E0507),
    border: Color(0x99E0B04A),
    cardRadius: 22,
    buttonRadius: 999,
    accent: Color(0xFFC50337),
    accentDeep: Color(0xFF8E0226),
    accentText: Color(0xFFFFC857),
    container: Color(0xFF5A0B22),
  ),
  PartyPalette(
    id: 1,
    name: 'Sarcelle',
    base: Color(0xFF03181A),
    cardFill: Color(0xB3031416),
    border: Color(0x8032C4B8),
    cardRadius: 26,
    buttonRadius: 999,
    accent: Color(0xFF14948C),
    accentDeep: Color(0xFF0B5C57),
    accentText: Color(0xFF7EE8DC),
    container: Color(0xFF0B3F3C),
  ),
  PartyPalette(
    id: 2,
    name: 'Ardoise',
    base: Color(0xFF0C0D10),
    cardFill: Color(0xB30B0C0F),
    border: Color(0x66AAB2BE),
    cardRadius: 18,
    buttonRadius: 999,
    accent: Color(0xFF6B7684),
    accentDeep: Color(0xFF3E4651),
    accentText: Color(0xFFD0D6DE),
    container: Color(0xFF2B3139),
  ),
  PartyPalette(
    id: 3,
    name: 'Nuit dorée',
    base: Color(0xFF0A1236),
    cardFill: Color(0xB30A1230),
    border: Color(0x99E5C45A),
    cardRadius: 20,
    buttonRadius: 999,
    accent: Color(0xFF2F4F9F),
    accentDeep: Color(0xFF1B2F66),
    accentText: Color(0xFFF2CE6B),
    container: Color(0xFF1A2650),
  ),
  PartyPalette(
    id: 4,
    name: 'Forêt',
    base: Color(0xFF0B180E),
    cardFill: Color(0xB308120A),
    border: Color(0x80B7D08F),
    cardRadius: 8,
    buttonRadius: 10,
    accent: Color(0xFF3F7D3A),
    accentDeep: Color(0xFF244A22),
    accentText: Color(0xFFD4E8A8),
    container: Color(0xFF1D3A1B),
  ),
  PartyPalette(
    id: 5,
    name: 'Bleu nuit',
    base: Color(0xFF06102A),
    cardFill: Color(0xB306102A),
    border: Color(0x802F6BC0),
    cardRadius: 14,
    buttonRadius: 14,
    accent: Color(0xFF2F66C9),
    accentDeep: Color(0xFF173F86),
    accentText: Color(0xFF9CC1FF),
    container: Color(0xFF12305F),
  ),
  PartyPalette(
    id: 6,
    name: 'Rose',
    base: Color(0xFF2B0818),
    cardFill: Color(0xB32A0816),
    border: Color(0x80FF8DB5),
    cardRadius: 28,
    buttonRadius: 999,
    accent: Color(0xFFD6336C),
    accentDeep: Color(0xFF9C1F4D),
    accentText: Color(0xFFFFA8C9),
    container: Color(0xFF5C1230),
  ),
  PartyPalette(
    id: 7,
    name: 'Violet',
    base: Color(0xFF1A0B3B),
    cardFill: Color(0xB31A0B3B),
    border: Color(0x80B392FF),
    cardRadius: 30,
    buttonRadius: 999,
    accent: Color(0xFF7E48D9),
    accentDeep: Color(0xFF512C99),
    accentText: Color(0xFFD2B8FF),
    container: Color(0xFF2F1A63),
  ),
];

/// Palette d'un thème, ou null = style de base de l'appli (aucun thème choisi, ou thème
/// supprimé comme l'ancien « Soleil »).
PartyPalette? paletteOf(int id) =>
    (id >= 0 && id < kPartyThemes.length) ? kPartyThemes[id] : null;
