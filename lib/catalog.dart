/// Minuscules + sans accents, caractère par caractère (même longueur que
/// le texte d'origine, pratique pour surligner la partie tapée).
const _from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿœ';
const _to = 'aaaaaaceeeeiiiinooooouuuuyyo';

String fold(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = _from.indexOf(ch);
    b.write(i >= 0 ? _to[i] : ch);
  }
  return b.toString();
}

// ---------- Articles de la liste de courses ----------

class CatalogItem {
  const CatalogItem(this.emoji, this.name, {this.limit, this.keywords = const []});
  final String emoji;
  final String name;

  /// Quantité conseillée par défaut.
  final int? limit;
  final List<String> keywords;
}

const List<CatalogItem> itemCatalog = [
  CatalogItem('🍾', 'Alcool', limit: 4, keywords: ['biere', 'vin', 'vodka', 'rhum']),
  CatalogItem('🍺', 'Bières', limit: 12, keywords: ['biere', 'alcool', 'pression']),
  CatalogItem('🍷', 'Vin', limit: 4, keywords: ['rouge', 'blanc', 'rose', 'alcool']),
  CatalogItem('🥂', 'Champagne', limit: 3, keywords: ['bulles', 'alcool', 'cremant']),
  CatalogItem('🍸', 'Alcool fort', limit: 3, keywords: ['vodka', 'rhum', 'whisky', 'gin', 'tequila']),
  CatalogItem('🍹', 'Cocktails', limit: 2, keywords: ['mojito', 'alcool']),
  CatalogItem('🥤', 'Boissons sans alcool', limit: 6, keywords: ['soda', 'coca', 'limonade', 'boisson']),
  CatalogItem('🧃', 'Jus de fruits', limit: 3, keywords: ['jus', 'orange', 'pomme']),
  CatalogItem('💧', 'Eau', limit: 6),
  CatalogItem('🥔', 'Chips', limit: 6, keywords: ['apero', 'snack']),
  CatalogItem('🥜', 'Cacahuètes', limit: 3, keywords: ['apero', 'snack', 'noix']),
  CatalogItem('🍕', 'Pizzas', limit: 4, keywords: ['pizza']),
  CatalogItem('🍔', 'Burgers', limit: 4, keywords: ['burger']),
  CatalogItem('🌭', 'Saucisses', limit: 2, keywords: ['merguez', 'barbecue', 'bbq']),
  CatalogItem('🥩', 'Viande', limit: 3, keywords: ['barbecue', 'bbq', 'steak', 'grillade']),
  CatalogItem('🥗', 'Salade', limit: 2, keywords: ['entree', 'legumes']),
  CatalogItem('🧀', 'Fromage', limit: 2),
  CatalogItem('🥖', 'Pain', limit: 3, keywords: ['baguette']),
  CatalogItem('🍰', 'Dessert', limit: 2),
  CatalogItem('🎂', 'Gâteau', limit: 1, keywords: ['anniversaire']),
  CatalogItem('🕯️', 'Bougies', limit: 1, keywords: ['anniversaire']),
  CatalogItem('🍫', 'Chocolat', limit: 2),
  CatalogItem('🍬', 'Bonbons', limit: 3),
  CatalogItem('🍿', 'Popcorn', limit: 2, keywords: ['cinema', 'film']),
  CatalogItem('🧊', 'Glaçons', limit: 10, keywords: ['glace', 'froid']),
  CatalogItem('🥛', 'Gobelets', limit: 2, keywords: ['verres']),
  CatalogItem('🍽️', 'Assiettes', limit: 2, keywords: ['couverts']),
  CatalogItem('🧻', 'Serviettes', limit: 2, keywords: ['papier']),
  CatalogItem('🗑️', 'Sacs poubelle', limit: 1),
  CatalogItem('🎈', 'Décoration', limit: 2, keywords: ['ballons', 'guirlande', 'deco']),
  CatalogItem('🔊', 'Enceinte', limit: 1, keywords: ['musique', 'son']),
  CatalogItem('🎲', 'Jeux de société', limit: 3, keywords: ['cartes', 'jeux']),
  CatalogItem('🔥', 'Charbon', limit: 2, keywords: ['barbecue', 'bbq']),
  CatalogItem('☕', 'Café', limit: 1, keywords: ['the']),
];

CatalogItem? findItem(String name) {
  final f = fold(name.trim());
  for (final c in itemCatalog) {
    if (fold(c.name) == f) return c;
  }
  return null;
}

List<CatalogItem> get popularItems => [
      for (final n in const ['Alcool', 'Chips', 'Boissons sans alcool', 'Glaçons', 'Pizzas', 'Gâteau'])
        ?findItem(n),
    ];

/// Recherche à la volée : début du nom > début d'un mot > contient > mot-clé.
List<CatalogItem> searchItems(String query, {int max = 8}) {
  final q = fold(query.trim());
  if (q.isEmpty) return popularItems;
  int score(CatalogItem c) {
    final n = fold(c.name);
    if (n.startsWith(q)) return 4;
    if (n.split(' ').any((w) => w.startsWith(q))) return 3;
    if (n.contains(q)) return 2;
    if (c.keywords.any((k) => fold(k).startsWith(q))) return 1;
    return 0;
  }

  final hits = itemCatalog.where((c) => score(c) > 0).toList()
    ..sort((a, b) => score(b).compareTo(score(a)));
  return hits.take(max).toList();
}

// ---------- Types de soirée ----------

class PartyTemplate {
  const PartyTemplate(this.emoji, this.name,
      {this.items = const [], this.surprise = false, this.keywords = const []});
  final String emoji;
  final String name;

  /// Noms d'articles suggérés (voir [itemCatalog]).
  final List<String> items;
  final bool surprise;
  final List<String> keywords;
}

const List<PartyTemplate> partyTemplates = [
  PartyTemplate('🎁', 'Anniv surprise',
      surprise: true,
      items: ['Gâteau', 'Bougies', 'Décoration', 'Boissons sans alcool', 'Chips'],
      keywords: ['surprise']),
  PartyTemplate('🎂', 'Anniversaire',
      items: ['Gâteau', 'Bougies', 'Boissons sans alcool', 'Chips', 'Alcool'],
      keywords: ['anniv', 'birthday', 'bday']),
  PartyTemplate('🍖', 'Barbecue',
      items: ['Viande', 'Saucisses', 'Charbon', 'Salade', 'Alcool', 'Boissons sans alcool'],
      keywords: ['bbq', 'grillade', 'grill']),
  PartyTemplate('🎲', 'Soirée jeux',
      items: ['Jeux de société', 'Chips', 'Boissons sans alcool', 'Pizzas'],
      keywords: ['jeux', 'jeu', 'societe']),
  PartyTemplate('🎬', 'Soirée ciné',
      items: ['Popcorn', 'Bonbons', 'Boissons sans alcool'],
      keywords: ['cinema', 'film', 'serie']),
  PartyTemplate('🏠', 'Crémaillère',
      items: ['Alcool', 'Chips', 'Pizzas', 'Gobelets'], keywords: ['cremaillere']),
  PartyTemplate('🥂', 'Nouvel an',
      items: ['Champagne', 'Chips', 'Glaçons', 'Alcool'], keywords: ['reveillon', 'sylvestre']),
  PartyTemplate('👋', 'Pot de départ',
      items: ['Gâteau', 'Alcool', 'Boissons sans alcool', 'Chips'],
      keywords: ['depart', 'retraite']),
  PartyTemplate('🍻', 'Apéro',
      items: ['Chips', 'Cacahuètes', 'Alcool', 'Boissons sans alcool', 'Fromage'],
      keywords: ['aperitif', 'apero', 'afterwork']),
  PartyTemplate('💍', 'Mariage',
      items: ['Champagne', 'Décoration', 'Gâteau'], keywords: ['evg', 'evjf']),
  PartyTemplate('🎉', 'Soirée entre amis',
      items: ['Alcool', 'Chips', 'Boissons sans alcool', 'Glaçons'], keywords: ['fete', 'party']),
];

/// Le type de soirée qui correspond au nom tapé (pour l'emoji et les suggestions).
PartyTemplate? templateFor(String name) {
  final fq = fold(name.trim());
  if (fq.isEmpty) return null;
  final words = fq.split(RegExp(r'[^a-z0-9]+'));
  for (final t in partyTemplates) {
    if (fq.contains(fold(t.name))) return t;
    for (final k in t.keywords) {
      if (words.any((w) => w.startsWith(k))) return t;
    }
  }
  return null;
}

/// Propositions pendant la frappe du nom.
List<PartyTemplate> suggestTemplates(String query, {int max = 5}) {
  final fq = fold(query.trim());
  if (fq.isEmpty) return const [];
  return partyTemplates
      .where((t) =>
          fold(t.name).contains(fq) || t.keywords.any((k) => fold(k).startsWith(fq)))
      .take(max)
      .toList();
}
