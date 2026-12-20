import 'models.dart';

/// Catalogue local de secours (hors-ligne ou si la recherche en ligne échoue).
/// Il couvre plein de genres ; la vraie recherche (iTunes, millions de titres)
/// est dans music_search.dart.
const Map<String, Map<String, List<String>>> _byGenre = {
  'Rap FR': {
    'Jul': ['Wesh alors', 'Tchikita', 'On m\'appelle l\'ovni', 'Bye bye'],
    'PNL': ['Au DD', 'Le monde ou rien', 'Naha'],
    'Ninho': ['Goutte d\'eau', 'Lettre à une femme', 'Jefe'],
    'Nekfeu': ['On verra', 'Tricheur', 'Ma dope'],
    'Orelsan': ['La pluie', 'Basique', 'Du propre'],
    'SCH': ['Champs-Élysées', 'Mafiosi', 'Gotham'],
  },
  'Pop FR': {
    'Aya Nakamura': ['Djadja', 'Pookie', 'Copines', 'Jolie nana'],
    'Stromae': ['Papaoutai', 'Alors on danse', 'Formidable', 'Santé'],
    'Angèle': ['Balance ton quoi', 'Tout oublier', 'Flou'],
    'Indila': ['Dernière danse', 'Tourner dans le vide'],
    'Maître Gims': ['Bella', 'Sapés comme jamais', 'Zombie'],
    'Louane': ['Jour 1', 'Avenir'],
    'Christine and the Queens': ['Tilted', 'Saint Claude'],
  },
  'Variété française': {
    'Johnny Hallyday': ['Allumer le feu', 'Que je t\'aime'],
    'Francis Cabrel': ['Je l\'aime à mourir', 'Petite Marie'],
    'Jean-Jacques Goldman': ['Au bout de mes rêves', 'Là-bas', 'Envole-moi'],
    'Daniel Balavoine': ['SOS d\'un terrien en détresse', 'L\'Aziza'],
    'Joe Dassin': ['Les Champs-Élysées', 'Et si tu n\'existais pas'],
    'Édith Piaf': ['La Vie en rose', 'Non, je ne regrette rien'],
  },
  'Pop': {
    'Dua Lipa': ['Don\'t Start Now', 'Levitating', 'Houdini'],
    'The Weeknd': ['Blinding Lights', 'Starboy', 'Save Your Tears'],
    'Rihanna': ['Umbrella', 'Diamonds', 'We Found Love'],
    'Pharrell Williams': ['Happy'],
    'Taylor Swift': ['Shake It Off', 'Anti-Hero', 'Blank Space'],
    'Ed Sheeran': ['Shape of You', 'Perfect', 'Thinking Out Loud'],
    'Bruno Mars': ['Uptown Funk', 'Locked Out of Heaven', '24K Magic'],
    'Harry Styles': ['As It Was', 'Watermelon Sugar'],
    'Lady Gaga': ['Bad Romance', 'Poker Face', 'Shallow'],
    'Ariana Grande': ['7 rings', 'Positions', 'Thank U, Next'],
  },
  'Dance / Électro': {
    'Daft Punk': ['One More Time', 'Get Lucky', 'Harder, Better, Faster, Stronger'],
    'David Guetta': ['Titanium', 'Without You', 'Memories'],
    'Avicii': ['Wake Me Up', 'Levels', 'Hey Brother'],
    'Calvin Harris': ['Summer', 'This Is What You Came For', 'Feel So Close'],
    'Martin Garrix': ['Animals', 'In the Name of Love'],
    'Swedish House Mafia': ['Don\'t You Worry Child', 'One'],
    'Kungs': ['This Girl', 'Don\'t You Know'],
    'Justice': ['D.A.N.C.E.', 'Genesis'],
  },
  'Rock': {
    'Queen': ['Bohemian Rhapsody', 'Don\'t Stop Me Now', 'We Will Rock You'],
    'AC/DC': ['Highway to Hell', 'Back in Black', 'Thunderstruck'],
    'Nirvana': ['Smells Like Teen Spirit', 'Come as You Are'],
    'Led Zeppelin': ['Stairway to Heaven', 'Whole Lotta Love'],
    'Red Hot Chili Peppers': ['Californication', 'Can\'t Stop'],
    'Coldplay': ['Viva la Vida', 'Yellow', 'Fix You'],
    'Imagine Dragons': ['Believer', 'Radioactive', 'Thunder'],
    'The Killers': ['Mr. Brightside', 'Somebody Told Me'],
  },
  'Années 80': {
    'Michael Jackson': ['Billie Jean', 'Thriller', 'Beat It'],
    'ABBA': ['Dancing Queen', 'Mamma Mia', 'Gimme! Gimme! Gimme!'],
    'Madonna': ['Like a Prayer', 'La Isla Bonita'],
    'Gloria Gaynor': ['I Will Survive'],
    'A-ha': ['Take On Me'],
    'Whitney Houston': ['I Wanna Dance with Somebody'],
    'Queen & David Bowie': ['Under Pressure'],
  },
  'Années 90 / 2000': {
    'Britney Spears': ['...Baby One More Time', 'Toxic'],
    'Backstreet Boys': ['I Want It That Way'],
    'Spice Girls': ['Wannabe'],
    'Eminem': ['Lose Yourself', 'Without Me', 'Stan'],
    'Outkast': ['Hey Ya!'],
    'Shakira': ['Hips Don\'t Lie', 'Waka Waka'],
    'Destiny\'s Child': ['Survivor', 'Say My Name'],
  },
  'Hip-hop / R&B': {
    'Kendrick Lamar': ['HUMBLE.', 'Not Like Us', 'Swimming Pools'],
    'Drake': ['God\'s Plan', 'One Dance', 'Hotline Bling'],
    'Travis Scott': ['SICKO MODE', 'goosebumps'],
    'Beyoncé': ['Crazy in Love', 'Halo', 'Single Ladies'],
    'Snoop Dogg': ['Drop It Like It\'s Hot'],
    'Dr. Dre': ['Still D.R.E.'],
    'SZA': ['Kill Bill', 'Snooze'],
  },
  'Latino / Reggaeton': {
    'Luis Fonsi': ['Despacito'],
    'Bad Bunny': ['Tití Me Preguntó', 'Dákiti', 'Me Porto Bonito'],
    'J Balvin': ['Mi Gente', 'Ginza'],
    'Daddy Yankee': ['Gasolina', 'Dura'],
    'Shakira & Bizarrap': ['BZRP Music Sessions #53'],
    'Ricky Martin': ['Livin\' la Vida Loca'],
  },
  'Afro / Reggae': {
    'Bob Marley': ['Three Little Birds', 'No Woman No Cry', 'Is This Love'],
    'Burna Boy': ['Last Last', 'Ye'],
    'Wizkid': ['Essence', 'Come Closer'],
    'Tiakola': ['Mélo'],
    'Dadju': ['Reine'],
    'Black M': ['Sur ma route'],
  },
  'Chill / Jazz / Classique': {
    'Norah Jones': ['Don\'t Know Why'],
    'Louis Armstrong': ['What a Wonderful World'],
    'Ludovico Einaudi': ['Nuvole Bianche', 'Experience'],
    'Beethoven': ['Für Elise', 'Symphonie n°9'],
    'Mozart': ['Eine kleine Nachtmusik'],
    'Frank Sinatra': ['Fly Me to the Moon', 'My Way'],
  },
  'Metal / Punk': {
    'Metallica': ['Enter Sandman', 'Nothing Else Matters'],
    'Linkin Park': ['In the End', 'Numb'],
    'Green Day': ['Basket Case', 'Boulevard of Broken Dreams'],
    'System of a Down': ['Chop Suey!', 'Toxicity'],
    'The Offspring': ['Pretty Fly'],
  },
};

/// Genres proposés en raccourcis quand la recherche est vide.
List<String> get genreShortcuts => _byGenre.keys.toList();

List<Track>? _all;

List<Track> get _catalog => _all ??= () {
      final out = <Track>[];
      _byGenre.forEach((genre, artists) {
        artists.forEach((artist, titles) {
          for (var i = 0; i < titles.length; i++) {
            // le 1er titre listé d'un artiste est « le plus connu »
            out.add(Track(titles[i], artist, 100 - i * 4, null, genre));
          }
        });
      });
      return out;
    }();

/// Recherche locale : titre, artiste ou genre (ex. « rap fr », « années 80 »).
List<Track> searchLocal(String query, {int limit = 30}) {
  final q = _norm(query);
  if (q.isEmpty) return [];
  int score(Track t) {
    final title = _norm(t.title);
    final artist = _norm(t.artist);
    final genre = _norm(t.genre ?? '');
    if (artist.startsWith(q) || title.startsWith(q)) return 3;
    if (genre == q) return 3;
    if (artist.contains(q) || title.contains(q)) return 2;
    if (genre.contains(q)) return 1;
    return 0;
  }

  final hits = _catalog.where((t) => score(t) > 0).toList()
    ..sort((a, b) {
      final byScore = score(b).compareTo(score(a));
      return byScore != 0 ? byScore : b.popularity.compareTo(a.popularity);
    });
  return hits.take(limit).toList();
}

String _norm(String s) {
  const from = 'àâäáãçéèêëíìîïñóòôöõúùûüýÿœ';
  const to = 'aaaaaceeeeiiiinooooouuuuyyo';
  final b = StringBuffer();
  for (final c in s.toLowerCase().trim().runes) {
    final ch = String.fromCharCode(c);
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString();
}
