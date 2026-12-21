import 'dart:ui';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/party_themes.dart';
import '../widgets.dart';
import '../theme/app_theme.dart';
import '../utils.dart';

/// Animation affichée la première fois qu'on rejoint une soirée :
///  1. la page de la soirée (infos, QR code…) se floute ;
///  2. « Tu as rejoint <soirée> » apparaît puis disparaît ;
///  3. trois cartes à faire glisser à droite ou à gauche
///     (infos · amis que je connais · courses à ramener) ;
///  4. « Passe une bonne soirée », puis le flou se retire.
class WelcomeOverlay extends StatefulWidget {
  const WelcomeOverlay(
      {super.key, required this.party, required this.onDone, this.palette});
  final Party party;

  /// Thème de la soirée (null = style de base de l'appli) : les cartes en reprennent les couleurs.
  final PartyPalette? palette;
  final VoidCallback onDone;

  @override
  State<WelcomeOverlay> createState() => _WelcomeOverlayState();
}

enum _Step { start, hello, cards, bye, out }

class _WelcomeOverlayState extends State<WelcomeOverlay> {
  _Step _step = _Step.start;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _wait(int ms) => Future.delayed(Duration(milliseconds: ms));

  Future<void> _run() async {
    await _wait(120);
    if (!mounted) return;
    setState(() => _step = _Step.hello); // le flou monte + le texte apparaît
    await _wait(2800);
    if (!mounted) return;
    setState(() => _step = _Step.cards); // le texte disparaît, les cartes arrivent
  }

  Future<void> _deckFinished() async {
    if (!mounted) return;
    setState(() => _step = _Step.bye);
    await _wait(2400);
    if (!mounted) return;
    setState(() => _step = _Step.out); // le flou se retire
    await _wait(800);
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final blurred = _step != _Step.start && _step != _Step.out;
    return Stack(
      children: [
        // Fond flouté : intercepte aussi les appuis (la page dessous est inactive)
        Positioned.fill(
          child: AbsorbPointer(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: blurred ? 1.0 : 0.0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => BackdropFilter(
                filter: ImageFilter.blur(
                    sigmaX: 0.001 + 16 * t, sigmaY: 0.001 + 16 * t),
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.55 * t)),
              ),
            ),
          ),
        ),

        // « Tu as rejoint … »
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: AnimatedOpacity(
                opacity: _step == _Step.hello ? 1 : 0,
                duration: const Duration(milliseconds: 700),
                child: AnimatedSlide(
                  offset: _step == _Step.hello ? Offset.zero : const Offset(0, 0.08),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Tu as rejoint',
                            textAlign: TextAlign.center,
                            style: tt.titleMedium?.copyWith(
                                fontSize: 18, color: AppColors.muted)),
                        const SizedBox(height: 8),
                        Text(widget.party.name,
                            textAlign: TextAlign.center,
                            style: tt.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Les cartes
        if (_step == _Step.cards)
          Positioned.fill(
            child: SafeArea(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 500),
                builder: (context, v, child) => Opacity(opacity: v, child: child),
                child: _CardDeck(
                    party: widget.party, palette: widget.palette, onFinished: _deckFinished),
              ),
            ),
          ),

        // « Passe une bonne soirée »
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: AnimatedOpacity(
                opacity: _step == _Step.bye ? 1 : 0,
                duration: const Duration(milliseconds: 600),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text('Passe une bonne soirée 🎶',
                      textAlign: TextAlign.center,
                      style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pile de 3 cartes opaques. La carte du dessus se glisse à droite ou à gauche ;
/// la suivante est visible derrière (avec son contenu) et vient prendre sa place.
class _CardDeck extends StatefulWidget {
  const _CardDeck({required this.party, required this.onFinished, this.palette});
  final Party party;
  final PartyPalette? palette;
  final VoidCallback onFinished;

  @override
  State<_CardDeck> createState() => _CardDeckState();
}

class _CardDeckState extends State<_CardDeck> {
  static const _count = 3;
  int _i = 0;
  double _dx = 0;
  bool _drag = false;
  bool _fly = false;

  void _onEnd(DragEndDetails d) {
    if (_fly) return;
    final v = d.primaryVelocity ?? 0;
    if (_dx.abs() > 90 || v.abs() > 700) {
      final dir = v.abs() > 700 ? v.sign : _dx.sign;
      final w = MediaQuery.of(context).size.width;
      setState(() {
        _drag = false;
        _fly = true;
        _dx = dir * w * 1.3;
      });
      Future.delayed(const Duration(milliseconds: 280), () {
        if (!mounted) return;
        if (_i + 1 >= _count) {
          widget.onFinished();
        } else {
          setState(() {
            _i++;
            _dx = 0;
            _fly = false;
          });
        }
      });
    } else {
      setState(() {
        _drag = false;
        _dx = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return LayoutBuilder(builder: (context, box) {
      final h = (box.maxHeight - 110).clamp(320.0, 480.0).toDouble();
      final w = (box.maxWidth * 0.86).clamp(280.0, 400.0).toDouble();
      // 0 = carte du dessus au repos, 1 = presque sortie : pilote l'arrivée de la suivante
      final progress = (_dx.abs() / (w * 0.7)).clamp(0.0, 1.0).toDouble();
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: w,
              height: h,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // cartes de derrière, de la plus loin à la plus proche.
                  // v3.2 : la carte juste derrière montre son vrai contenu, et grandit
                  // à mesure que la carte du dessus glisse (on la voit arriver).
                  for (var k = _count - 1; k > _i; k--)
                    if (k <= _i + 2)
                      Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(
                              0, 14.0 * (k - _i) - 14.0 * progress * (k - _i == 1 ? 1 : 0.5)),
                          child: Transform.scale(
                            scale: 1 -
                                0.05 * (k - _i) +
                                0.05 * progress * (k - _i == 1 ? 1 : 0.5),
                            child: _CardShell(
                              palette: widget.palette,
                              // seule la carte juste derrière affiche son contenu
                              child: k == _i + 1
                                  ? IgnorePointer(child: _content(k, tt))
                                  : const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),
                  // carte du dessus
                  Positioned.fill(
                    child: GestureDetector(
                      onHorizontalDragStart: (_) {
                        if (!_fly) setState(() => _drag = true);
                      },
                      onHorizontalDragUpdate: (d) {
                        if (_fly) return;
                        setState(() => _dx += d.delta.dx);
                      },
                      onHorizontalDragEnd: _onEnd,
                      onHorizontalDragCancel: () {
                        if (_fly) return;
                        setState(() {
                          _drag = false;
                          _dx = 0;
                        });
                      },
                      child: AnimatedContainer(
                        key: ValueKey('top$_i'),
                        duration: _drag ? Duration.zero : const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        transformAlignment: Alignment.center,
                        transform: Matrix4.translationValues(_dx, 0, 0)
                          ..rotateZ(_dx / 1400),
                        child: _CardShell(palette: widget.palette, child: _content(_i, tt)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var k = 0; k < _count; k++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: k == _i ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: k == _i ? Colors.white : Colors.white30,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text('← glisse la carte →',
                style: tt.bodySmall?.copyWith(color: AppColors.muted)),
          ],
        ),
      );
    });
  }

  Widget _content(int i, TextTheme tt) {
    switch (i) {
      case 0:
        return _InfoCard(party: widget.party);
      case 1:
        return _FriendsCard(party: widget.party);
      default:
        return _ShoppingCard(party: widget.party);
    }
  }
}

/// Carte pleine (opaque) : jamais de transparence, donc jamais de superposition visible.
class _CardShell extends StatelessWidget {
  const _CardShell({required this.child, this.palette});
  final Widget child;
  final PartyPalette? palette;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          // carte opaque aux couleurs du thème de la soirée
          color: palette == null
              ? const Color(0xFF17101A)
              : Color.alphaBlend(palette!.cardFill, palette!.base),
          borderRadius: BorderRadius.circular(palette?.cardRadius.clamp(16.0, 32.0) ?? 26),
          border: Border.all(color: palette?.border ?? AppColors.glassBorder),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 30,
                offset: const Offset(0, 12)),
          ],
        ),
        child: child,
      );
}

Widget _title(BuildContext context, IconData icon, String title, String sub) {
  final tt = Theme.of(context).textTheme;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Icon(icon, color: PartyLook.maybeOf(context)?.accentText ?? AppColors.accentText),
        const SizedBox(width: 10),
        Expanded(
            child: Text(title,
                style: tt.titleLarge?.copyWith(fontSize: 21, color: AppColors.text))),
      ]),
      const SizedBox(height: 4),
      Text(sub, style: tt.bodyMedium?.copyWith(color: AppColors.muted)),
      const SizedBox(height: 16),
    ],
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final me = appState.me.id;
    final people = party.maxPeople == null
        ? '${party.members.length} personne(s)'
        : '${party.members.length} / ${party.maxPeople} personnes';
    final place = party.canSeeLocation(me)
        ? (party.address.isEmpty ? 'Lieu à définir' : party.address)
        : 'Lieu masqué par l\'organisateur';
    Widget row(IconData i, String t) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            Icon(i, size: 22, color: AppColors.muted),
            const SizedBox(width: 14),
            Expanded(child: Text(t, style: tt.titleMedium?.copyWith(fontSize: 16))),
          ]),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(context, Icons.info_outline_rounded, 'Les infos', 'Tout ce qu\'il faut savoir'),
        row(Icons.event, fmtDate(party.date)),
        row(Icons.schedule, fmtTime(party.date)),
        row(Icons.group_outlined, people),
        row(party.canSeeLocation(me) ? Icons.place_outlined : Icons.lock_outline, place),
        const Spacer(),
        Center(
            child: Text('Glisse pour continuer',
                style: tt.bodySmall?.copyWith(color: AppColors.muted))),
      ],
    );
  }
}

class _FriendsCard extends StatelessWidget {
  const _FriendsCard({required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final friends = appState.knownFriendsIn(party);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(context, Icons.waving_hand_outlined, 'Tes amis',
            'Ceux que tu connais déjà ici'),
        Expanded(
          child: friends.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.sentiment_neutral_rounded,
                          size: 46, color: AppColors.muted),
                      const SizedBox(height: 12),
                      Text('C\'est l\'occasion de se faire des amis !',
                          textAlign: TextAlign.center,
                          style: tt.titleMedium?.copyWith(fontSize: 20)),
                    ],
                  ),
                )
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final f in friends)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(children: [
                          UserAvatar(id: f.member.id, name: f.member.shownName, radius: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.member.shownName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.titleMedium?.copyWith(fontSize: 16)),
                                Text(
                                    f.count == 0
                                        ? 'Dans tes amis'
                                        : '${f.count} soirée${f.count > 1 ? 's' : ''} en commun',
                                    style: tt.bodySmall?.copyWith(color: AppColors.muted)),
                              ],
                            ),
                          ),
                        ]),
                      ),
                  ],
                ),
        ),
        Center(
            child: Text('Glisse pour continuer',
                style: tt.bodySmall?.copyWith(color: AppColors.muted))),
      ],
    );
  }
}

class _ShoppingCard extends StatelessWidget {
  const _ShoppingCard({required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final me = appState.me.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title(context, Icons.shopping_basket_outlined,
                'N\'oublie pas de ramener quelque chose', 'Choisis ce que tu apportes'),
            Expanded(
              child: party.items.isEmpty
                  ? Center(
                      child: Text('Rien à ramener pour l\'instant.',
                          textAlign: TextAlign.center,
                          style: tt.bodyMedium?.copyWith(color: AppColors.muted)))
                  : SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final it in party.items)
                            _ItemChip(
                              item: it,
                              selected: (it.brought[me] ?? 0) > 0,
                              onTap: () {
                                if (!appState.toggleBring(it)) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(SnackBar(
                                        content: Text('${it.name} : il y en a déjà assez !')));
                                }
                              },
                            ),
                        ],
                      ),
                    ),
            ),
            Center(
                child: Text('Tu peux le faire plus tard',
                    style: tt.bodySmall?.copyWith(color: AppColors.muted))),
          ],
        );
      },
    );
  }
}

class _ItemChip extends StatelessWidget {
  const _ItemChip({required this.item, required this.selected, required this.onTap});
  final ShoppingItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final full = item.isFull && !selected;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Theme.of(context).colorScheme.primary : AppColors.glassFillStrong,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
              color: selected ? Theme.of(context).colorScheme.primary : AppColors.glassBorder),
        ),
        child: Opacity(
          opacity: full ? 0.45 : 1,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(item.emoji),
            const SizedBox(width: 6),
            Flexible(
              child: Text(item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              const Icon(Icons.check_rounded, size: 16, color: Colors.white),
            ],
          ]),
        ),
      ),
    );
  }
}
