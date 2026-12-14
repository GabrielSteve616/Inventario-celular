import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Desenhos dos itens do catálogo, feitos em Canvas (sem imagens).
/// Cada desenho tem uma proporção natural; se o bloco estiver na outra
/// orientação (item girado), o desenho gira junto.
abstract final class ItemArt {
  /// Proporção natural (largura / altura) de cada desenho.
  static const _aspect = <String, double>{
    'estojo_caneta': .42,
    'penal': .7,
    'steam_deck': 2.45,
    'tablet': 1.45,
    'carregador_deck': 1,
    'carregador_celular': 1,
    'caderno_desenho': 1.42,
    'caderno_desenho_grande': .6,
    'livro': 1.42,
    'guarda_chuva': .3,
    'celular': .52,
    'notebook': 1.35,
    'garrafa': .34,
    'carteira': 1.6,
    'chaves': 1,
    'fone': 1,
  };

  static bool has(String? kind) => _aspect.containsKey(kind);

  /// Desenha [kind] ocupando [size], mantendo a proporção e girando se preciso.
  static void paint(Canvas canvas, Size size, String kind) {
    final aspect = _aspect[kind];
    if (aspect == null) return;
    var w = size.width, h = size.height;
    final rotate = (aspect - 1).abs() > .05 && (w - h).abs() > 1 && (aspect > 1) != (w > h);
    canvas.save();
    if (rotate) {
      canvas.translate(w / 2, h / 2);
      canvas.rotate(-math.pi / 2);
      canvas.translate(-h / 2, -w / 2);
      final t = w;
      w = h;
      h = t;
    }
    final pad = math.min(w, h) * .08;
    final aw = w - pad * 2, ah = h - pad * 2;
    double rw, rh;
    if (aw / ah > aspect) {
      rh = ah;
      rw = rh * aspect;
    } else {
      rw = aw;
      rh = rw / aspect;
    }
    final r = Rect.fromCenter(center: Offset(w / 2, h / 2), width: rw, height: rh);
    switch (kind) {
      case 'estojo_caneta':
        _estojo(canvas, r);
      case 'penal':
        _penal(canvas, r);
      case 'steam_deck':
        _steamDeck(canvas, r);
      case 'tablet':
        _tablet(canvas, r);
      case 'carregador_deck':
        _carregadorDeck(canvas, r);
      case 'carregador_celular':
        _carregadorCelular(canvas, r);
      case 'caderno_desenho':
        _cadernoDesenho(canvas, r);
      case 'caderno_desenho_grande':
        _cadernoGrande(canvas, r);
      case 'livro':
        _livro(canvas, r);
      case 'guarda_chuva':
        _guardaChuva(canvas, r);
      case 'celular':
        _celular(canvas, r);
      case 'notebook':
        _notebook(canvas, r);
      case 'garrafa':
        _garrafa(canvas, r);
      case 'carteira':
        _carteira(canvas, r);
      case 'chaves':
        _chaves(canvas, r);
      case 'fone':
        _fone(canvas, r);
    }
    canvas.restore();
  }

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;
  static Paint _grad(Rect r, List<Color> colors, {bool vertical = true}) => Paint()
    ..shader = LinearGradient(
      begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
      end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
      colors: colors,
    ).createShader(r);

  static Offset _p(Rect r, double fx, double fy) =>
      Offset(r.left + r.width * fx, r.top + r.height * fy);

  static void _dashed(Canvas c, Offset a, Offset b, Paint p, double dash) {
    final d = (b - a).distance;
    if (d == 0) return;
    final dir = (b - a) / d;
    for (var t = 0.0; t < d; t += dash * 2) {
      c.drawLine(a + dir * t, a + dir * math.min(t + dash, d), p);
    }
  }

  // ---------- desenhos ----------

  static void _estojo(Canvas c, Rect r) {
    final body = RRect.fromRectAndRadius(r, Radius.circular(r.width * .45));
    c.drawRRect(body, _grad(r, const [Color(0xff4a7fb5), Color(0xff2a4e78)], vertical: false));
    c.drawRRect(body, _stroke(const Color(0xff17304d), r.width * .05));
    final x = r.center.dx;
    final teeth = _stroke(const Color(0xffd5dae2), r.width * .05);
    for (var y = r.top + r.height * .1; y < r.bottom - r.height * .08; y += r.height * .045) {
      c.drawLine(Offset(x - r.width * .08, y), Offset(x + r.width * .08, y), teeth);
    }
    final tab = Rect.fromCenter(center: _p(r, .5, .14), width: r.width * .32, height: r.height * .09);
    c.drawRRect(RRect.fromRectAndRadius(tab, Radius.circular(r.width * .06)), _fill(const Color(0xffe8c35a)));
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + r.width * .18, r.top + r.height * .08, r.width * .1, r.height * .8), Radius.circular(r.width * .05)),
      _fill(const Color(0x33ffffff)),
    );
  }

  static void _penal(Canvas c, Rect r) {
    final outer = RRect.fromRectAndRadius(r, Radius.circular(r.width * .08));
    c.drawRRect(outer, _fill(const Color(0xff3a3f47)));
    _dashed(c, _p(r, .04, .03), _p(r, .96, .03), _stroke(const Color(0xffb7bcc4), r.width * .02), r.width * .03);
    final inner = r.deflate(r.width * .07);
    c.drawRRect(RRect.fromRectAndRadius(inner, Radius.circular(r.width * .04)), _fill(const Color(0xff262a30)));
    const pens = [Color(0xffd94b4b), Color(0xff3f7fd9), Color(0xff42a65a), Color(0xffe8c35a), Color(0xff1b1b1b)];
    for (var row = 0; row < 2; row++) {
      final top = inner.top + inner.height * (row == 0 ? .06 : .54);
      final ph = inner.height * .4;
      for (var i = 0; i < 5; i++) {
        final pw = inner.width * .12;
        final left = inner.left + inner.width * .07 + i * inner.width * .175;
        final pen = Rect.fromLTWH(left, top, pw, ph);
        final color = pens[(i + row * 2) % pens.length];
        c.drawRRect(RRect.fromRectAndRadius(pen, Radius.circular(pw * .4)), _fill(color));
        c.drawRect(Rect.fromLTWH(left, top, pw, ph * .22), _fill(Color.lerp(color, Colors.black, .35)!));
      }
      c.drawRect(
        Rect.fromLTWH(inner.left, top + ph * .5, inner.width, inner.height * .05),
        _fill(const Color(0xff59606b)),
      );
    }
  }

  static void _steamDeck(Canvas c, Rect r) {
    final h = r.height;
    final body = RRect.fromRectAndRadius(r, Radius.circular(h * .38));
    c.drawRRect(body, _grad(r, const [Color(0xff3a3c41), Color(0xff222327)]));
    c.drawRRect(body, _stroke(const Color(0xff111214), h * .03));
    final screen = Rect.fromCenter(center: r.center, width: r.width * .44, height: h * .66);
    c.drawRRect(RRect.fromRectAndRadius(screen, Radius.circular(h * .04)), _fill(const Color(0xff0b0d12)));
    final glass = screen.deflate(h * .05);
    c.drawRect(glass, _grad(glass, const [Color(0xff1d3557), Color(0xff2f6690), Color(0xff1a2c47)]));
    final btn = _fill(const Color(0xff15161a));
    final light = _fill(const Color(0xff6f747c));
    for (final side in [-1.0, 1.0]) {
      double fx(double v) => side < 0 ? v : 1 - v;
      // analógico
      final stick = _p(r, fx(.2), .3);
      c.drawCircle(stick, h * .12, btn);
      c.drawCircle(stick, h * .075, light);
      // trackpad
      final pad = Rect.fromCenter(center: _p(r, fx(.165), .7), width: h * .26, height: h * .26);
      c.drawRRect(RRect.fromRectAndRadius(pad, Radius.circular(h * .05)), btn);
      if (side < 0) {
        // direcional
        final d = _p(r, fx(.075), .32);
        final s = h * .05;
        c.drawRect(Rect.fromCenter(center: d, width: s * 3, height: s), light);
        c.drawRect(Rect.fromCenter(center: d, width: s, height: s * 3), light);
      } else {
        // botões ABXY
        final d = _p(r, fx(.075), .32);
        final s = h * .07;
        for (final o in [Offset(0, -s), Offset(0, s), Offset(-s, 0), Offset(s, 0)]) {
          c.drawCircle(d + o, h * .035, light);
        }
      }
    }
  }

  static void _tablet(Canvas c, Rect r) {
    final body = RRect.fromRectAndRadius(r, Radius.circular(r.height * .09));
    c.drawRRect(body, _fill(const Color(0xff1d1f24)));
    c.drawRRect(body, _stroke(const Color(0xff8a9099), r.height * .02));
    final screen = r.deflate(r.height * .07);
    c.drawRRect(
      RRect.fromRectAndRadius(screen, Radius.circular(r.height * .03)),
      _grad(screen, const [Color(0xff3a6db0), Color(0xff7aa7d9), Color(0xff2c4f80)], vertical: false),
    );
    c.drawCircle(_p(r, .5, .035), r.height * .015, _fill(const Color(0xff4a4f57)));
    // ícones na tela
    final icon = _fill(const Color(0x66ffffff));
    for (var i = 0; i < 4; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(screen.left + screen.width * (.1 + i * .2), screen.top + screen.height * .2, screen.width * .1, screen.width * .1),
          Radius.circular(screen.width * .02),
        ),
        icon,
      );
    }
  }

  static void _carregadorDeck(Canvas c, Rect r) {
    // cabo enrolado
    final cable = _stroke(const Color(0xffd4d6da), r.width * .05);
    final center = _p(r, .66, .58);
    for (var i = 0; i < 3; i++) {
      c.drawOval(Rect.fromCenter(center: center, width: r.width * (.46 - i * .1), height: r.height * (.5 - i * .1)), cable);
    }
    final plug = Rect.fromCenter(center: _p(r, .86, .2), width: r.width * .1, height: r.height * .2);
    c.drawLine(_p(r, .86, .3), _p(r, .82, .38), cable);
    c.drawRRect(RRect.fromRectAndRadius(plug, Radius.circular(r.width * .03)), _fill(const Color(0xffeceef1)));
    // fonte
    final brick = Rect.fromLTWH(r.left + r.width * .04, r.top + r.height * .22, r.width * .5, r.height * .62);
    c.drawRRect(RRect.fromRectAndRadius(brick, Radius.circular(r.width * .08)), _grad(brick, const [Color(0xfff4f5f7), Color(0xffc7cad0)]));
    c.drawRRect(RRect.fromRectAndRadius(brick, Radius.circular(r.width * .08)), _stroke(const Color(0xff8f949b), r.width * .02));
    final prong = _fill(const Color(0xffb9bdc4));
    c.drawRect(Rect.fromLTWH(brick.left + brick.width * .25, brick.top - r.height * .14, brick.width * .1, r.height * .14), prong);
    c.drawRect(Rect.fromLTWH(brick.left + brick.width * .65, brick.top - r.height * .14, brick.width * .1, r.height * .14), prong);
    c.drawCircle(brick.center, brick.width * .12, _stroke(const Color(0xff9ea3aa), r.width * .02));
  }

  /// Carregador de celular: cubo com pinos e cabo USB-C preto enrolado.
  static void _carregadorCelular(Canvas c, Rect r) {
    // cabo enrolado (preto, para diferenciar do carregador do Deck)
    final cable = _stroke(const Color(0xff2b2d33), r.width * .055);
    final coil = _p(r, .62, .64);
    for (var i = 0; i < 3; i++) {
      c.drawOval(Rect.fromCenter(center: coil, width: r.width * (.62 - i * .14), height: r.height * (.56 - i * .13)), cable);
    }
    c.drawLine(_p(r, .9, .5), _p(r, .92, .18), cable);
    final plug = Rect.fromCenter(center: _p(r, .92, .13), width: r.width * .09, height: r.height * .14);
    c.drawRRect(RRect.fromRectAndRadius(plug, Radius.circular(r.width * .025)), _fill(const Color(0xff3a3d44)));
    c.drawRect(Rect.fromCenter(center: plug.topCenter, width: r.width * .05, height: r.height * .05), _fill(const Color(0xffb9bdc4)));
    // cubo da fonte
    final cube = Rect.fromLTWH(r.left + r.width * .06, r.top + r.height * .2, r.width * .42, r.height * .42);
    final rr = RRect.fromRectAndRadius(cube, Radius.circular(r.width * .07));
    final prong = _fill(const Color(0xffb9bdc4));
    c.drawRect(Rect.fromLTWH(cube.left + cube.width * .24, r.top + r.height * .04, cube.width * .13, r.height * .17), prong);
    c.drawRect(Rect.fromLTWH(cube.left + cube.width * .63, r.top + r.height * .04, cube.width * .13, r.height * .17), prong);
    c.drawRRect(rr, _grad(cube, const [Color(0xfff6f7f9), Color(0xffcfd2d7)]));
    c.drawRRect(rr, _stroke(const Color(0xff8f949b), r.width * .02));
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: cube.center, width: cube.width * .4, height: cube.height * .15), Radius.circular(r.width * .02)),
      _fill(const Color(0xff3a3d42)),
    );
  }

  /// Caderno de desenho com espiral, folha creme com um esboço e lápis.
  static void _cadernoDesenho(Canvas c, Rect r) {
    final cover = RRect.fromRectAndRadius(r, Radius.circular(r.height * .05));
    c.drawRRect(cover, _fill(const Color(0xff1f2024)));
    final page = Rect.fromLTRB(r.left + r.width * .03, r.top + r.height * .13, r.right - r.width * .03, r.bottom - r.height * .05);
    c.drawRect(page, _grad(page, const [Color(0xfff3ead6), Color(0xffe2d6bb)]));
    // espiral no topo
    final ring = _stroke(const Color(0xffc3c8cf), r.height * .035);
    for (var x = r.left + r.width * .06; x < r.right - r.width * .04; x += r.width * .065) {
      c.drawArc(Rect.fromCenter(center: Offset(x, r.top + r.height * .11), width: r.width * .035, height: r.height * .16), math.pi * .9, math.pi * 1.2, false, ring);
    }
    // esboço a grafite: montanhas e sol
    final pencil = _stroke(const Color(0xff55565c), r.height * .022);
    final hills = Path()
      ..moveTo(page.left + page.width * .06, page.bottom - page.height * .18)
      ..lineTo(page.left + page.width * .3, page.top + page.height * .38)
      ..lineTo(page.left + page.width * .45, page.top + page.height * .6)
      ..lineTo(page.left + page.width * .62, page.top + page.height * .3)
      ..lineTo(page.left + page.width * .9, page.bottom - page.height * .18);
    c.drawPath(hills, pencil);
    c.drawLine(Offset(page.left + page.width * .06, page.bottom - page.height * .18), Offset(page.left + page.width * .9, page.bottom - page.height * .18), pencil);
    c.drawCircle(Offset(page.left + page.width * .8, page.top + page.height * .24), page.height * .1, pencil);
    final hatch = _stroke(const Color(0x6655565c), r.height * .015);
    for (var i = 0; i < 4; i++) {
      final fx = .36 + i * .035;
      c.drawLine(Offset(page.left + page.width * fx, page.top + page.height * (.5 + i * .03)), Offset(page.left + page.width * (fx + .05), page.bottom - page.height * .22), hatch);
    }
    // lápis em diagonal
    c.save();
    c.translate(page.left + page.width * .48, page.bottom - page.height * .1);
    c.rotate(-.18);
    final len = page.width * .42, th = page.height * .09;
    c.drawRect(Rect.fromLTWH(0, -th / 2, len, th), _fill(const Color(0xffe8b33a)));
    c.drawRect(Rect.fromLTWH(len, -th / 2, th * .9, th), _fill(const Color(0xffd98a8a)));
    final tip = Path()
      ..moveTo(0, -th / 2)
      ..lineTo(-th * 1.4, 0)
      ..lineTo(0, th / 2)
      ..close();
    c.drawPath(tip, _fill(const Color(0xffe9d2a8)));
    c.drawCircle(Offset(-th * 1.25, 0), th * .18, _fill(const Color(0xff2b2b2b)));
    c.restore();
  }

  /// Caderno de desenho grande (em pé): capa preta com elástico, espiral
  /// no topo e uma folha com um esboço de vaso de planta.
  static void _cadernoGrande(Canvas c, Rect r) {
    final cover = RRect.fromRectAndRadius(r, Radius.circular(r.width * .05));
    c.drawRRect(cover, _grad(r, const [Color(0xff2a2b30), Color(0xff16171a)], vertical: false));
    final page = Rect.fromLTRB(r.left + r.width * .07, r.top + r.height * .1, r.right - r.width * .12, r.bottom - r.height * .04);
    c.drawRect(page, _grad(page, const [Color(0xfff3ead6), Color(0xffe0d3b6)]));
    // espiral
    final ring = _stroke(const Color(0xffc3c8cf), r.width * .035);
    for (var x = r.left + r.width * .12; x < r.right - r.width * .14; x += r.width * .1) {
      c.drawArc(Rect.fromCenter(center: Offset(x, r.top + r.height * .085), width: r.width * .06, height: r.height * .07), math.pi * .9, math.pi * 1.2, false, ring);
    }
    // elástico vertical da capa
    c.drawRect(Rect.fromLTWH(r.right - r.width * .09, r.top, r.width * .045, r.height), _fill(const Color(0xffb0607a)));
    // esboço: vaso com planta
    final pencil = _stroke(const Color(0xff55565c), r.width * .025);
    final pot = Path()
      ..moveTo(page.left + page.width * .3, page.top + page.height * .62)
      ..lineTo(page.left + page.width * .7, page.top + page.height * .62)
      ..lineTo(page.left + page.width * .62, page.top + page.height * .86)
      ..lineTo(page.left + page.width * .38, page.top + page.height * .86)
      ..close();
    c.drawPath(pot, pencil);
    c.drawLine(Offset(page.center.dx, page.top + page.height * .62), Offset(page.center.dx, page.top + page.height * .25), pencil);
    for (final (fy, side) in [(.32, -1.0), (.42, 1.0), (.52, -1.0)]) {
      final base = Offset(page.center.dx, page.top + page.height * fy);
      final leaf = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(base.dx + side * page.width * .28, base.dy - page.height * .08, base.dx + side * page.width * .3, base.dy + page.height * .02)
        ..quadraticBezierTo(base.dx + side * page.width * .12, base.dy + page.height * .04, base.dx, base.dy);
      c.drawPath(leaf, pencil);
    }
    final hatch = _stroke(const Color(0x6655565c), r.width * .015);
    for (var i = 0; i < 4; i++) {
      final y = page.top + page.height * (.67 + i * .045);
      c.drawLine(Offset(page.left + page.width * .36, y), Offset(page.left + page.width * .5, y + page.height * .03), hatch);
    }
  }

  /// Livro de leitura deitado: capa dura com título, lombada e marcador.
  static void _livro(Canvas c, Rect r) {
    // páginas aparecendo embaixo e à direita
    final pages = Rect.fromLTRB(r.left + r.width * .04, r.top + r.height * .06, r.right, r.bottom);
    c.drawRRect(RRect.fromRectAndRadius(pages, Radius.circular(r.height * .03)), _fill(const Color(0xfff0e6cf)));
    final lines = _stroke(const Color(0x33a08a60), r.height * .01);
    for (var i = 1; i < 4; i++) {
      final y = pages.bottom - r.height * .015 * i;
      c.drawLine(Offset(pages.left + r.width * .06, y), Offset(pages.right - r.width * .01, y), lines);
    }
    // capa
    final cover = Rect.fromLTRB(r.left, r.top, r.right - r.width * .025, r.bottom - r.height * .05);
    final rr = RRect.fromRectAndRadius(cover, Radius.circular(r.height * .04));
    c.drawRRect(rr, _grad(cover, const [Color(0xff2f5d50), Color(0xff1d3d34)]));
    // lombada
    c.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(cover.left, cover.top, cover.width * .1, cover.height),
        topLeft: Radius.circular(r.height * .04),
        bottomLeft: Radius.circular(r.height * .04),
      ),
      _fill(const Color(0xff163029)),
    );
    final gold = const Color(0xffd9b45a);
    for (final fy in [.18, .82]) {
      c.drawLine(Offset(cover.left + cover.width * .02, cover.top + cover.height * fy), Offset(cover.left + cover.width * .08, cover.top + cover.height * fy), _stroke(gold, r.height * .02));
    }
    // moldura e título em dourado
    final frame = Rect.fromLTRB(cover.left + cover.width * .2, cover.top + cover.height * .14, cover.right - cover.width * .1, cover.bottom - cover.height * .14);
    c.drawRect(frame, _stroke(gold.withValues(alpha: .8), r.height * .015));
    c.drawLine(Offset(frame.left + frame.width * .18, frame.top + frame.height * .3), Offset(frame.right - frame.width * .18, frame.top + frame.height * .3), _stroke(gold, r.height * .045));
    c.drawLine(Offset(frame.left + frame.width * .28, frame.top + frame.height * .48), Offset(frame.right - frame.width * .28, frame.top + frame.height * .48), _stroke(gold.withValues(alpha: .8), r.height * .025));
    c.drawCircle(Offset(frame.center.dx, frame.top + frame.height * .74), frame.height * .1, _stroke(gold.withValues(alpha: .8), r.height * .015));
    // marcador de fita
    final ribbon = Path()
      ..moveTo(cover.right - cover.width * .2, cover.bottom - r.height * .02)
      ..lineTo(cover.right - cover.width * .2, r.bottom + r.height * .0)
      ..lineTo(cover.right - cover.width * .17, r.bottom - r.height * .03)
      ..lineTo(cover.right - cover.width * .14, r.bottom)
      ..lineTo(cover.right - cover.width * .14, cover.bottom - r.height * .02)
      ..close();
    c.drawPath(ribbon, _fill(const Color(0xffc0392b)));
  }

  static void _guardaChuva(Canvas c, Rect r) {
    final w = r.width;
    // ponta
    c.drawLine(_p(r, .5, 0), _p(r, .5, .08), _stroke(const Color(0xff9aa0a8), w * .12));
    // tecido dobrado
    final canopy = Path()
      ..moveTo(r.left + w * .42, r.top + r.height * .07)
      ..lineTo(r.left + w * .58, r.top + r.height * .07)
      ..lineTo(r.left + w * .92, r.top + r.height * .66)
      ..quadraticBezierTo(r.left + w * .5, r.top + r.height * .72, r.left + w * .08, r.top + r.height * .66)
      ..close();
    c.drawPath(canopy, _grad(r, const [Color(0xff3c6a9e), Color(0xff1f3b5c)], vertical: false));
    final fold = _stroke(const Color(0x55000000), w * .05);
    c.drawLine(_p(r, .5, .1), _p(r, .36, .66), fold);
    c.drawLine(_p(r, .5, .1), _p(r, .64, .66), fold);
    // tira de velcro
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + w * .14, r.top + r.height * .4, w * .72, r.height * .06), Radius.circular(w * .1)),
      _fill(const Color(0xffe8c35a)),
    );
    // cabo em J
    final handle = _stroke(const Color(0xff7a5230), w * .2);
    c.drawLine(_p(r, .5, .68), _p(r, .5, .88), handle);
    final hook = Path()
      ..moveTo(r.left + w * .5, r.top + r.height * .88)
      ..arcToPoint(Offset(r.left + w * .1, r.top + r.height * .88), radius: Radius.circular(w * .2), clockwise: true);
    c.drawPath(hook, handle);
  }

  static void _celular(Canvas c, Rect r) {
    final body = RRect.fromRectAndRadius(r, Radius.circular(r.width * .16));
    c.drawRRect(body, _fill(const Color(0xff1b1c20)));
    c.drawRRect(body, _stroke(const Color(0xff7d838c), r.width * .025));
    final screen = r.deflate(r.width * .06);
    c.drawRRect(
      RRect.fromRectAndRadius(screen, Radius.circular(r.width * .12)),
      _grad(screen, const [Color(0xff4b2f7a), Color(0xffb55d8c), Color(0xffe39b5a)]),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: _p(r, .5, .07), width: r.width * .3, height: r.width * .08), Radius.circular(r.width * .04)),
      _fill(const Color(0xff0a0a0c)),
    );
    c.drawRect(Rect.fromLTWH(r.right - r.width * .01, r.top + r.height * .22, r.width * .03, r.height * .12), _fill(const Color(0xff7d838c)));
    c.drawLine(_p(r, .35, .93), _p(r, .65, .93), _stroke(const Color(0xaaffffff), r.width * .025));
  }

  static void _notebook(Canvas c, Rect r) {
    final lid = Rect.fromLTWH(r.left + r.width * .08, r.top, r.width * .84, r.height * .66);
    c.drawRRect(RRect.fromRectAndRadius(lid, Radius.circular(r.height * .04)), _fill(const Color(0xff2a2c31)));
    final screen = lid.deflate(r.height * .04);
    c.drawRect(screen, _grad(screen, const [Color(0xff24476e), Color(0xff4f86b8)]));
    final base = Path()
      ..moveTo(r.left + r.width * .06, r.top + r.height * .68)
      ..lineTo(r.right - r.width * .06, r.top + r.height * .68)
      ..lineTo(r.right, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..close();
    c.drawPath(base, _grad(r, const [Color(0xffb5bac2), Color(0xff8c929b)]));
    final key = _fill(const Color(0xff4a4e55));
    for (var row = 0; row < 3; row++) {
      final y = r.top + r.height * (.72 + row * .07);
      final inset = r.width * (.1 - row * .015);
      c.drawRect(Rect.fromLTRB(r.left + inset, y, r.right - inset, y + r.height * .04), key);
    }
  }

  static void _garrafa(Canvas c, Rect r) {
    final w = r.width;
    final body = Rect.fromLTWH(r.left, r.top + r.height * .22, w, r.height * .78);
    final rr = RRect.fromRectAndRadius(body, Radius.circular(w * .3));
    c.drawRRect(rr, _fill(const Color(0x664fa3d8)));
    c.save();
    c.clipRRect(rr);
    c.drawRect(Rect.fromLTRB(body.left, body.top + body.height * .3, body.right, body.bottom), _fill(const Color(0xcc2f86c4)));
    c.restore();
    c.drawRRect(rr, _stroke(const Color(0xffa9d4ef), w * .06));
    c.drawRect(Rect.fromLTWH(r.left + w * .25, r.top + r.height * .12, w * .5, r.height * .11), _fill(const Color(0xffa9d4ef)));
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + w * .18, r.top, w * .64, r.height * .13), Radius.circular(w * .1)),
      _fill(const Color(0xff2c3e50)),
    );
  }

  static void _carteira(Canvas c, Rect r) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height * .14));
    c.drawRRect(rr, _grad(r, const [Color(0xff7d5232), Color(0xff563720)]));
    final flap = RRect.fromRectAndCorners(
      Rect.fromLTWH(r.left, r.top, r.width, r.height * .42),
      topLeft: Radius.circular(r.height * .14),
      topRight: Radius.circular(r.height * .14),
      bottomLeft: Radius.circular(r.height * .1),
      bottomRight: Radius.circular(r.height * .1),
    );
    c.drawRRect(flap, _fill(const Color(0xff8c5e3a)));
    c.drawCircle(_p(r, .5, .42), r.height * .08, _fill(const Color(0xffd9b45a)));
    final stitch = _stroke(const Color(0x88f0d9b0), r.height * .025);
    _dashed(c, _p(r, .05, .88), _p(r, .95, .88), stitch, r.height * .05);
  }

  static void _chaves(Canvas c, Rect r) {
    final ring = _p(r, .3, .28);
    c.drawCircle(ring, r.width * .18, _stroke(const Color(0xffc9ced6), r.width * .05));
    void key(double angle, Color color) {
      c.save();
      c.translate(ring.dx, ring.dy);
      c.rotate(angle);
      final s = r.width;
      c.drawCircle(Offset(0, s * .22), s * .12, _fill(color));
      c.drawCircle(Offset(0, s * .22), s * .04, _fill(const Color(0xff2a2a2a)));
      c.drawRect(Rect.fromLTWH(-s * .04, s * .3, s * .08, s * .42), _fill(color));
      c.drawRect(Rect.fromLTWH(s * .04, s * .5, s * .07, s * .05), _fill(color));
      c.drawRect(Rect.fromLTWH(s * .04, s * .62, s * .09, s * .05), _fill(color));
      c.restore();
    }

    key(-.6, const Color(0xffd4b55a));
    key(-.15, const Color(0xffb9c0c8));
  }

  static void _fone(Canvas c, Rect r) {
    final band = Path()
      ..moveTo(r.left + r.width * .16, r.top + r.height * .62)
      ..cubicTo(r.left + r.width * .12, r.top - r.height * .08, r.right - r.width * .12, r.top - r.height * .08, r.right - r.width * .16, r.top + r.height * .62);
    c.drawPath(band, _stroke(const Color(0xff2b2c31), r.width * .1));
    c.drawPath(band, _stroke(const Color(0xff4a4c53), r.width * .03));
    for (final fx in [.04, .66]) {
      final cup = Rect.fromLTWH(r.left + r.width * fx, r.top + r.height * .5, r.width * .3, r.height * .46);
      c.drawRRect(RRect.fromRectAndRadius(cup, Radius.circular(r.width * .1)), _fill(const Color(0xff3a3b40)));
      c.drawRRect(RRect.fromRectAndRadius(cup.deflate(r.width * .05), Radius.circular(r.width * .07)), _fill(const Color(0xffd9a441)));
    }
  }
}

/// Pintor que usa [ItemArt] (para uso em CustomPaint).
class ItemArtPainter extends CustomPainter {
  const ItemArtPainter(this.kind);
  final String kind;

  @override
  void paint(Canvas canvas, Size size) => ItemArt.paint(canvas, size, kind);

  @override
  bool shouldRepaint(covariant ItemArtPainter old) => old.kind != kind;
}
