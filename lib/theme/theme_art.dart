import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'party_themes.dart';

/// Dessin vectoriel d'un thème de soirée (formes simples inspirées de chaque image :
/// nuages, vagues, courbes de niveau, losanges…). Il se redessine à n'importe
/// quelle taille : plein écran derrière la page, en petit sur une carte ou une pastille.
class ThemeArt extends StatelessWidget {
  const ThemeArt(this.palette, {super.key, this.strength = 1});
  final PartyPalette palette;

  /// Intensité des motifs (1 = plein écran ; un peu moins sur les cartes).
  final double strength;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: _ArtPainter(palette.id, palette.base, strength),
          size: Size.infinite,
        ),
      );
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.id, this.base, this.k);
  final int id;
  final Color base;
  final double k;

  Paint _f(Color col, [double a = 1]) =>
      Paint()..color = col.withValues(alpha: math.min(1.0, a * k));

  Paint _s(Color col, double a, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = col.withValues(alpha: math.min(1.0, a * k));

  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty) return;
    c.drawRect(Offset.zero & s, Paint()..color = base);
    c.save();
    c.clipRect(Offset.zero & s);
    final rnd = math.Random(id * 7919 + 13);
    switch (id) {
      case 1:
        _teal(c, s);
      case 2:
        _grey(c, s, rnd);
      case 3:
        _navyGold(c, s, rnd);
      case 4:
        _forest(c, s);
      case 5:
        _blueOrnament(c, s);
      case 6:
        _rose(c, s);
      case 7:
        _violet(c, s, rnd);
      default:
        _redGold(c, s, rnd);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_ArtPainter o) => o.id != id || o.k != k || o.base != base;

  // ------------------------------------------------------------------ formes

  /// Bande ondulée pleine (de la vague jusqu'en bas).
  Path _wave(Size s, double y, double amp, double f1, double ph, {double f2 = 0, double a2 = 0}) {
    final p = Path();
    const step = 6.0;
    for (double x = 0; x <= s.width + step; x += step) {
      final t = x / s.width * 2 * math.pi;
      final yy = y + amp * math.sin(t * f1 + ph) + a2 * math.sin(t * f2 + ph * 1.7);
      x == 0 ? p.moveTo(x, yy) : p.lineTo(x, yy);
    }
    return p;
  }

  Path _closeBelow(Path line, Size s) => Path.from(line)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..close();

  /// Nuage simple : quelques cercles réunis en une seule silhouette.
  Path _cloud(Offset c, double w) {
    final r = w / 4;
    Path p = Path()..addOval(Rect.fromCircle(center: c + Offset(-w * .28, 0), radius: r * .9));
    for (final o in const [(-.10, -.22, 1.1), (.14, -.12, 1.0), (.30, .02, .85)]) {
      p = Path.combine(
        PathOperation.union,
        p,
        Path()..addOval(Rect.fromCircle(center: c + Offset(w * o.$1, w * o.$2), radius: r * o.$3)),
      );
    }
    return Path.combine(
      PathOperation.union,
      p,
      Path()
        ..addRRect(RRect.fromRectAndRadius(
          Rect.fromCenter(center: c + Offset(0, r * .35), width: w * .9, height: r * 1.1),
          Radius.circular(r * .55),
        )),
    );
  }

  Path _scaled(Path p, Offset c, double k2) => p.transform((Matrix4.translationValues(c.dx, c.dy, 0)
        ..multiply(Matrix4.diagonal3Values(k2, k2, 1))
        ..multiply(Matrix4.translationValues(-c.dx, -c.dy, 0)))
      .storage);

  /// Forme arrondie irrégulière (taches, courbes de niveau).
  Path _blob(Offset c, double r, double a, double b, double k2, double k3) {
    final p = Path();
    const n = 72;
    for (var i = 0; i <= n; i++) {
      final t = i / n * 2 * math.pi;
      final rr = r * (1 + k2 * math.sin(2 * t + a) + k3 * math.sin(3 * t + b));
      final pt = c + Offset(math.cos(t) * rr, math.sin(t) * rr);
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  Path _spiral(Offset c, double r, {double turns = 2.6}) {
    final p = Path();
    const n = 90;
    for (var i = 0; i <= n; i++) {
      final t = i / n * turns * 2 * math.pi;
      final rr = r * i / n;
      final pt = c + Offset(math.cos(t) * rr, math.sin(t) * rr);
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p;
  }

  Path _diamond(Offset c, double r) => Path()
    ..moveTo(c.dx, c.dy - r)
    ..lineTo(c.dx + r, c.dy)
    ..lineTo(c.dx, c.dy + r)
    ..lineTo(c.dx - r, c.dy)
    ..close();

  void _dash(Canvas c, Offset a, Offset b, Paint p) {
    final d = b - a;
    final len = d.distance;
    if (len == 0) return;
    final dir = d / len;
    for (var t = 0.0; t < len; t += 10) {
      c.drawLine(a + dir * t, a + dir * math.min(t + 5, len), p);
    }
  }

  // ------------------------------------------------------------------ thèmes

  /// 0 · Rouge & or : nuages rouges cerclés d'or, vagues dorées concentriques,
  /// petits nuages dorés de tailles variées, étincelles et fines étoiles.
  void _redGold(Canvas c, Size s, math.Random rnd) {
    const gold = Color(0xFFE0B04A);
    const paleGold = Color(0xFFF6DC93);
    const red = Color(0xFF9E1220);
    const deepRed = Color(0xFF5E0A14);
    final w = s.width, h = s.height;
    final ctr = Offset(w * 1.08, h * .45);
    // vagues dorées concentriques (une sur trois plus marquée)
    for (var i = 1; i <= 11; i++) {
      final major = i % 3 == 0;
      c.drawCircle(ctr, w * (.12 + i * .065), _s(gold, major ? .34 : .17, major ? 1.5 : 1.0));
    }
    // grands nuages rouges : double liseré d'or + reflet intérieur + spirale dorée
    for (final t in const [(.10, .08, .70), (.02, .30, .42), (.88, .94, .80), (.28, 1.0, .46), (.95, .62, .30)]) {
      final cc = Offset(w * t.$1, h * t.$2);
      final path = _cloud(cc, w * t.$3);
      c.drawPath(path, _f(red, .55));
      c.drawPath(_scaled(path, cc + Offset(0, w * t.$3 * .05), .86), _f(deepRed, .28));
      c.drawPath(path, _s(gold, .55, 1.3));
      for (final kk in const [.78, .58, .40]) {
        c.drawPath(_scaled(path, cc, kk), _s(gold, kk > .5 ? .30 : .20, 1.0));
      }
      c.drawPath(_spiral(cc + Offset(w * t.$3 * .16, -w * t.$3 * .02), w * t.$3 * .06, turns: 2.2),
          _s(paleGold, .32, 1.0));
    }
    // petits nuages dorés : tailles très différentes (minuscules, moyens, quelques gros)
    for (var i = 0; i < 12; i++) {
      final cc = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
      final size = w * (.03 + math.pow(rnd.nextDouble(), 1.8) * .13);
      final path = _cloud(cc, size);
      c.drawPath(path, _f(gold, .22 + rnd.nextDouble() * .20));
      if (size > w * .07) c.drawPath(path, _s(paleGold, .35, .9));
    }
    // étincelles (petits losanges) et poussière d'or
    for (var i = 0; i < 14; i++) {
      final cc = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
      c.drawPath(_diamond(cc, w * (.008 + rnd.nextDouble() * .014)), _f(paleGold, .45));
    }
    for (var i = 0; i < 40; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h), .5 + rnd.nextDouble() * .9,
          _f(gold, .45));
    }
  }

  /// 1 · Sarcelle : volutes de fumée en bandes ondulées.
  void _teal(Canvas c, Size s) {
    const cols = [
      Color(0xFF0B4F52), Color(0xFF0F6B6A), Color(0xFF127E7A),
      Color(0xFF0A3F42), Color(0xFF0E5C5C), Color(0xFF072C2E),
    ];
    for (var i = 0; i < cols.length; i++) {
      final y = s.height * (.08 + i * .17);
      final line = _wave(s, y, s.height * .05, 1.3 + i * .25, i * 1.1, f2: 2.7, a2: s.height * .015);
      c.drawPath(_closeBelow(line, s), _f(cols[i], .55));
      c.drawPath(line, _s(const Color(0xFF5FE0D2), .28, 1.0));
      c.drawPath(line.shift(const Offset(0, 4)), _s(Colors.black, .35, 1.0));
    }
  }

  /// 2 · Ardoise : nuages gris et spirales, de tailles bien différentes.
  void _grey(Canvas c, Size s, math.Random rnd) {
    const tones = [Color(0xFF6A717C), Color(0xFF4A505A), Color(0xFF8A919C)];
    const light = Color(0xFFC5CBD5);
    final w = s.width, h = s.height;
    // largeurs (en fraction de l'écran) : de très petit à très grand
    const widths = [.95, .28, .62, .18, .78, .36, .50, .22, .85, .32, .58, .14];
    for (var i = 0; i < widths.length; i++) {
      final cc = Offset(w * (.08 + .84 * ((i * .37) % 1)), h * (.04 + .94 * i / (widths.length - 1)));
      final wd = w * widths[i];
      final path = _cloud(cc, wd);
      c.drawPath(path, _f(tones[i % 3], .30));
      c.drawPath(path, _s(light, .30, 1.1));
      if (wd > w * .3) c.drawPath(_scaled(path, cc, .72), _s(light, .14, .9));
      // spirale dans le nuage : sa taille ne suit pas toujours celle du nuage
      final sr = wd * (.05 + .08 * rnd.nextDouble());
      c.drawPath(_spiral(cc + Offset(wd * .2, -wd * .08), sr, turns: 2.0 + rnd.nextDouble()),
          _s(light, .28, 1.0));
    }
    // spirales isolées de tailles variées
    for (var i = 0; i < 7; i++) {
      final cc = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
      final r = w * (.025 + math.pow(rnd.nextDouble(), 1.6) * .11);
      c.drawPath(_spiral(cc, r, turns: 2.2 + rnd.nextDouble()), _s(light, .22, 1.0));
    }
  }

  /// 3 · Nuit dorée : nuages crème et marine cerclés d'or, étoiles.
  void _navyGold(Canvas c, Size s, math.Random rnd) {
    const gold = Color(0xFFE5C45A);
    const cream = Color(0xFFF3E6C4);
    const navy = Color(0xFF22346B);
    final w = s.width, h = s.height;
    for (var i = 0; i < 70; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h), .6 + rnd.nextDouble() * .9,
          _f(gold, .5));
    }
    for (final t in const [(.2, .12, .8, 0), (.85, .35, .7, 1), (.15, .55, .7, 1), (.75, .80, .9, 0), (.2, 1.0, .8, 0)]) {
      final cc = Offset(w * t.$1, h * t.$2);
      final path = _cloud(cc, w * t.$3);
      c.drawPath(path, t.$4 == 0 ? _f(navy, .75) : _f(cream, .22));
      c.drawPath(path, _s(gold, .60, 1.3));
      for (final kk in const [.82, .64, .46]) {
        c.drawPath(_scaled(path, cc, kk), _s(gold, .30, 1.0));
      }
    }
  }

  /// 4 · Forêt : courbes de niveau et quadrillage en pointillés.
  void _forest(Canvas c, Size s) {
    const line = Color(0xFFCFE3B0);
    final w = s.width, h = s.height;
    final cell = w / 6;
    for (var i = 1; i < 6; i++) {
      _dash(c, Offset(cell * i, 0), Offset(cell * i, h), _s(line, .10, .8));
    }
    for (var y = cell; y < h; y += cell) {
      _dash(c, Offset(0, y), Offset(w, y), _s(line, .10, .8));
    }
    final centers = [Offset(w * .25, h * .2), Offset(w * .78, h * .5), Offset(w * .3, h * .82)];
    for (var ci = 0; ci < centers.length; ci++) {
      for (var k2 = 1; k2 <= 8; k2++) {
        final major = k2 % 4 == 0;
        c.drawPath(
          _blob(centers[ci], w * .05 * k2, ci * 1.3, ci * .7 + k2 * .12, .12, .07),
          _s(line, major ? .5 : .2, major ? 1.6 : .8),
        );
      }
    }
  }

  /// 5 · Bleu nuit : motif répété de nuages en spirale et de losanges.
  void _blueOrnament(Canvas c, Size s) {
    const line = Color(0xFF3A6FC4);
    final w = s.width, h = s.height;
    final cell = w / 3.0;
    for (var row = -1; row * cell * .85 < h + cell; row++) {
      final y = row * cell * .85 + cell * .5;
      final off = row.isOdd ? cell / 2 : 0.0;
      for (var col = -1; col * cell < w + cell; col++) {
        final cc = Offset(col * cell + off + cell / 2, y);
        c.drawPath(_spiral(cc, cell * .22), _s(line, .30, 1.1));
        c.drawPath(Path()..addArc(Rect.fromCircle(center: cc, radius: cell * .34), math.pi * .15, math.pi * 1.1),
            _s(line, .22, 1.0));
        final kx = cc + Offset(cell / 2, cell * .42);
        c.drawPath(_diamond(kx, cell * .08), _s(line, .30, 1.0));
        c.drawPath(_diamond(kx, cell * .04), _s(line, .30, 1.0));
      }
    }
  }

  /// 6 · Rose : bandes ondulées superposées, du bordeaux au rose.
  void _rose(Canvas c, Size s) {
    const cols = [
      Color(0xFF3B0B22), Color(0xFF5E1236), Color(0xFF8A1D4E),
      Color(0xFFB02A62), Color(0xFFC94477), Color(0xFFD9638E),
    ];
    for (var i = 0; i < cols.length; i++) {
      final line = _wave(s, s.height * (.10 + i * .165), s.height * .07, .8 + i * .12, i * .9);
      c.drawPath(_closeBelow(line, s), _f(cols[i], .85));
    }
  }

  /// 7 · Violet : taches arrondies superposées.
  void _violet(Canvas c, Size s, math.Random rnd) {
    const cols = [Color(0xFF3A1A78), Color(0xFF5B2FB0), Color(0xFF8A5CE0), Color(0xFFB794F4)];
    final w = s.width, h = s.height;
    for (var i = 0; i < 9; i++) {
      final cc = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
      final r = w * (.18 + rnd.nextDouble() * .22);
      for (var j = 0; j < 3; j++) {
        c.drawPath(_blob(cc, r * (1 - j * .28), i + j * 1.0, i * .7 + j, .22, .15),
            _f(cols[(i + j) % 4], j == 0 ? .40 : .35));
      }
    }
    for (var i = 0; i < 8; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h), w * .018, _f(cols[3], .5));
    }
  }
}
