import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../models/inventory.dart';
import '../theme/maleta_theme.dart';

/// Posições dos bolsos no desenho da mochila Bagaggio (vista de frente):
/// alça de mão e zíper principal em cima; no corpo, o compartimento
/// principal, o bolso superior frontal e os dois bolsos frontais lado a
/// lado; a etiqueta embaixo; um bolso lateral aberto de cada lado.
class BagLayout {
  BagLayout._(this.cell, this.size, this.body, this.panels);

  static const header = 19.0;
  static const pad = 4.0;
  static const gap = 7.0;
  static const bodyPad = 10.0;

  /// Espaço no topo do corpo para o zíper principal.
  static const topPad = 18.0;

  /// Espaço embaixo para a etiqueta emborrachada e a base reforçada.
  static const labelArea = 32.0;
  static const handle = 26.0;
  static const overlap = 4.0;
  static const feet = 6.0;

  /// Espessura da borda do bolso (somada nos dois lados).
  static const border = 1.0;

  final double cell;
  final Size size;
  final Rect body;

  /// Retângulo externo de cada bolso (cabeçalho + grade), por id.
  final Map<String, Rect> panels;

  static Size panelSize(Compartment c, double s) =>
      Size(c.cols * s + pad * 2 + border * 2, c.rows * s + pad * 2 + header + border * 2);

  /// Moldura de couro em volta do interior da maleta.
  static const caseFrame = 20.0;

  static BagLayout compute(Bag bag, double s) {
    if (bag.layout == BagLayoutKind.maleta) return _computeCase(bag, s);
    final comps = bag.compartments;
    final sides = comps.where((c) => c.kind == PocketKind.side).toList();
    final left = sides.isNotEmpty ? sides[0] : null;
    final right = sides.length > 1 ? sides[1] : null;
    final fronts = comps.where((c) => c.kind == PocketKind.front).toList();
    final rows = <List<Compartment>>[
      for (final c in comps.where((c) => c.kind == PocketKind.base)) [c],
      for (final c in comps.where((c) => c.kind == PocketKind.zipper)) [c],
      if (fronts.isNotEmpty) fronts,
      for (final c in sides.skip(2)) [c],
    ];
    double rowW(List<Compartment> r) =>
        r.fold(0.0, (a, c) => a + panelSize(c, s).width) + gap * (r.length - 1);
    double rowH(List<Compartment> r) => r.fold(0.0, (a, c) => math.max(a, panelSize(c, s).height));

    final centerW = rows.fold(0.0, (a, r) => math.max(a, rowW(r)));
    final contentH = rows.fold(0.0, (a, r) => a + rowH(r)) + gap * math.max(0, rows.length - 1);
    final bodyLeft = left != null ? panelSize(left, s).width - overlap : 0.0;
    final body = Rect.fromLTWH(bodyLeft, handle, centerW + bodyPad * 2, topPad + contentH + labelArea);

    final panels = <String, Rect>{};
    var y = body.top + topPad;
    for (final r in rows) {
      var x = body.left + bodyPad + (centerW - rowW(r)) / 2;
      for (final c in r) {
        final ps = panelSize(c, s);
        panels[c.id] = Rect.fromLTWH(x, y, ps.width, ps.height);
        x += ps.width + gap;
      }
      y += rowH(r) + gap;
    }

    Rect sideRect(Compartment c, double x) {
      final ps = panelSize(c, s);
      final top = math.max(body.top + topPad, body.bottom - ps.height - labelArea);
      return Rect.fromLTWH(x, top, ps.width, ps.height);
    }

    var width = body.right;
    if (left != null) panels[left.id] = sideRect(left, 0);
    if (right != null) {
      final r = sideRect(right, body.right - overlap);
      panels[right.id] = r;
      width = r.right;
    }
    return BagLayout._(s, Size(width, body.bottom + feet), body, panels);
  }

  /// Maleta: alça em cima e os compartimentos lado a lado dentro da moldura.
  static BagLayout _computeCase(Bag bag, double s) {
    final sizes = [for (final c in bag.compartments) panelSize(c, s)];
    final innerW = sizes.fold(0.0, (a, z) => a + z.width) + gap * math.max(0, sizes.length - 1);
    final innerH = sizes.fold(0.0, (a, z) => math.max(a, z.height));
    final body = Rect.fromLTWH(0, handle + 4, innerW + caseFrame * 2, innerH + caseFrame * 2);
    final panels = <String, Rect>{};
    var x = body.left + caseFrame;
    for (var i = 0; i < sizes.length; i++) {
      panels[bag.compartments[i].id] = Offset(x, body.top + caseFrame) & sizes[i];
      x += sizes[i].width + gap;
    }
    return BagLayout._(s, Size(body.width, body.bottom + 2), body, panels);
  }

  /// Pintor do corpo de acordo com o modelo da bolsa.
  static CustomPainter bodyPainter(Bag bag, BagLayout layout) => bag.layout == BagLayoutKind.maleta
      ? CaseBodyPainter(layout)
      : BagBodyPainter(layout, BagStyle.of(bag.style));

  /// Maior tamanho de quadrado (em pixels) para a mochila caber em [max].
  static double fitCell(Bag bag, Size max, {double min = 10, double limit = 64}) {
    var lo = min, hi = limit;
    for (var i = 0; i < 18; i++) {
      final mid = (lo + hi) / 2;
      final size = compute(bag, mid).size;
      if (size.width <= max.width && size.height <= max.height) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo.floorToDouble();
  }
}

/// Desenha o corpo da mochila Bagaggio preta: alças acolchoadas das
/// costas, alça de mão, tecido, zíper principal prateado, costura,
/// etiqueta emborrachada e base reforçada.
class BagBodyPainter extends CustomPainter {
  const BagBodyPainter(this.layout, this.style);
  final BagLayout layout;
  final BagStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final body = layout.body;
    final dark = Color.lerp(style.base, Colors.black, .5)!;

    _straps(canvas, body);

    // alça de mão (acolchoada)
    final hw = math.min(body.width * .18, 64.0);
    final handle = Path()
      ..moveTo(body.center.dx - hw, body.top + 8)
      ..cubicTo(
        body.center.dx - hw, body.top - BagLayout.handle * 1.1,
        body.center.dx + hw, body.top - BagLayout.handle * 1.1,
        body.center.dx + hw, body.top + 8,
      );
    canvas.drawPath(
      handle,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      handle,
      Paint()
        ..color = style.highlight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // pés
    final foot = Paint()..color = dark;
    for (final fx in [.12, .88]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(body.left + body.width * fx, body.bottom + 2), width: 22, height: 8),
          const Radius.circular(3),
        ),
        foot,
      );
    }

    // corpo
    final topR = math.min(44.0, body.width * .2);
    final top = Radius.circular(topR);
    const bottom = Radius.circular(16);
    final rr = RRect.fromRectAndCorners(body, topLeft: top, topRight: top, bottomLeft: bottom, bottomRight: bottom);
    canvas.drawShadow(Path()..addRRect(rr), Colors.black, 10, false);
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.9),
          radius: 1.3,
          colors: [style.highlight, style.base],
        ).createShader(body),
    );

    // base reforçada
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(Rect.fromLTRB(body.left, body.bottom - 12, body.right, body.bottom), Paint()..color = dark);
    canvas.restore();

    // costura tracejada
    final stitch = Paint()
      ..color = Colors.white.withValues(alpha: .14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    _dashed(canvas, Path()..addRRect(rr.deflate(4)), stitch, 5, 9);

    _mainZipper(canvas, body, topR);
    _label(canvas, body);

    canvas.drawRRect(rr, Paint()
      ..color = Colors.black.withValues(alpha: .6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  /// Duas alças acolchoadas das costas, aparecendo pelos lados do corpo.
  void _straps(Canvas canvas, Rect body) {
    for (final side in [-1.0, 1.0]) {
      final cx = body.center.dx;
      final start = Offset(cx + side * body.width * .22, body.top + 6);
      final edge = side < 0 ? body.left : body.right;
      final end = Offset(edge + side * 8, body.top + body.height * .62);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(
          start.dx + side * body.width * .25, body.top - 6,
          edge + side * 14, body.top + body.height * .2,
          end.dx, end.dy,
        );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xff0b0c0e)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xff24262b)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round,
      );
      _dashed(
        canvas,
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: .12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
        4,
        7,
      );
    }
  }

  /// Zíper principal prateado contornando o topo, com dois puxadores.
  void _mainZipper(Canvas canvas, Rect body, double topR) {
    const inset = 9.0;
    final r = math.max(4.0, topR - inset);
    final drop = math.min(body.height * .25, 60.0);
    final path = Path()
      ..moveTo(body.left + inset, body.top + topR + drop)
      ..lineTo(body.left + inset, body.top + topR)
      ..arcToPoint(Offset(body.left + topR, body.top + inset), radius: Radius.circular(r))
      ..lineTo(body.right - topR, body.top + inset)
      ..arcToPoint(Offset(body.right - inset, body.top + topR), radius: Radius.circular(r))
      ..lineTo(body.right - inset, body.top + topR + drop);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff08090a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    _dashed(
      canvas,
      path,
      Paint()
        ..color = BagStyle.silver
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
      1.4,
      3,
    );
    for (final dx in [-9.0, 9.0]) {
      paintZipperPull(canvas, Offset(body.center.dx + dx, body.top + inset));
    }
  }

  /// Etiqueta emborrachada com o logotipo, centralizada embaixo.
  void _label(Canvas canvas, Rect body) {
    final rect = Rect.fromCenter(center: Offset(body.center.dx, body.bottom - 22), width: 66, height: 15);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.drawRRect(rr, Paint()..color = const Color(0xff1c1d21));
    canvas.drawRRect(rr, Paint()
      ..color = const Color(0xff4a4d55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
    final text = TextPainter(
      text: const TextSpan(
        text: 'BAGAGGIO',
        style: TextStyle(
          fontFamily: 'Roboto',
          color: Color(0xffb7bcc4),
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, rect.center - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(covariant BagBodyPainter old) =>
      old.layout.size != layout.size || old.layout.body != layout.body || old.style != style;
}

/// Desenha a maleta de inventário aberta: alça de couro, moldura com
/// costura, cantoneiras e fechos de metal e o forro escuro por dentro.
class CaseBodyPainter extends CustomPainter {
  const CaseBodyPainter(this.layout);
  final BagLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final body = layout.body;
    final metal = Paint()..color = CaseColors.metal;
    final metalEdge = Paint()
      ..color = CaseColors.metalDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // alça: suportes de metal e couro arredondado
    final hw = math.min(body.width * .16, 58.0);
    for (final dx in [-hw, hw]) {
      final mount = Rect.fromCenter(center: Offset(body.center.dx + dx, body.top - 3), width: 14, height: 10);
      canvas.drawRRect(RRect.fromRectAndRadius(mount, const Radius.circular(2)), metal);
      canvas.drawRRect(RRect.fromRectAndRadius(mount, const Radius.circular(2)), metalEdge);
    }
    final grip = RRect.fromRectAndRadius(
      Rect.fromLTRB(body.center.dx - hw - 4, body.top - BagLayout.handle, body.center.dx + hw + 4, body.top - 8),
      const Radius.circular(10),
    );
    canvas.drawRRect(grip, Paint()..color = CaseColors.leatherDark);
    canvas.drawRRect(grip.deflate(4), Paint()..color = CaseColors.leather);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(grip.left + 10, grip.top + 3, grip.right - 10, grip.top + 6),
        const Radius.circular(2),
      ),
      Paint()..color = CaseColors.leatherLight.withValues(alpha: .7),
    );

    // corpo de couro
    final rr = RRect.fromRectAndRadius(body, const Radius.circular(12));
    canvas.drawShadow(Path()..addRRect(rr), Colors.black, 12, false);
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.5, -.8),
          radius: 1.4,
          colors: [CaseColors.leatherLight, CaseColors.leather, CaseColors.leatherDark],
        ).createShader(body),
    );
    // textura: riscos finos e irregulares no couro
    final grain = Paint()
      ..color = Colors.black.withValues(alpha: .08)
      ..strokeWidth = 1;
    final rnd = math.Random(7);
    canvas.save();
    canvas.clipRRect(rr);
    for (var i = 0; i < 90; i++) {
      final p = Offset(body.left + rnd.nextDouble() * body.width, body.top + rnd.nextDouble() * body.height);
      canvas.drawLine(p, p + Offset(4 + rnd.nextDouble() * 8, rnd.nextDouble() * 2 - 1), grain);
    }
    canvas.restore();

    // costura
    _dashed(
      canvas,
      Path()..addRRect(rr.deflate(6)),
      Paint()
        ..color = const Color(0x55e8cfa0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
      5,
      9,
    );

    // forro interno (rebaixo atrás dos compartimentos)
    final inner = body.deflate(BagLayout.caseFrame - 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(inner, const Radius.circular(6)),
      Paint()..color = Colors.black.withValues(alpha: .45),
    );

    // cantoneiras de metal
    const k = 16.0;
    for (final corner in [body.topLeft, body.topRight, body.bottomLeft, body.bottomRight]) {
      final sx = corner.dx == body.left ? 1.0 : -1.0;
      final sy = corner.dy == body.top ? 1.0 : -1.0;
      final path = Path()
        ..moveTo(corner.dx, corner.dy + sy * 12)
        ..quadraticBezierTo(corner.dx, corner.dy, corner.dx + sx * 12, corner.dy)
        ..lineTo(corner.dx + sx * k, corner.dy)
        ..lineTo(corner.dx, corner.dy + sy * k)
        ..close();
      canvas.drawPath(path, metal);
      canvas.drawPath(path, metalEdge);
      canvas.drawCircle(corner + Offset(sx * 5, sy * 5), 1.6, Paint()..color = CaseColors.metalDark);
    }

    // fechos na borda de cima
    for (final fx in [.18, .82]) {
      final c = Offset(body.left + body.width * fx, body.top + 4);
      final plate = Rect.fromCenter(center: c, width: 22, height: 12);
      canvas.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(3)), metal);
      canvas.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(3)), metalEdge);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: c + const Offset(0, 1), width: 10, height: 5), const Radius.circular(1.5)),
        Paint()..color = CaseColors.metalDark,
      );
    }

    canvas.drawRRect(rr, Paint()
      ..color = Colors.black.withValues(alpha: .6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant CaseBodyPainter old) => old.layout.body != layout.body;
}

/// Puxador de zíper metálico prateado pendurado em [at].
void paintZipperPull(Canvas canvas, Offset at) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 6, height: 5), const Radius.circular(1.5)),
    Paint()..color = BagStyle.silver,
  );
  final tab = RRect.fromRectAndRadius(Rect.fromLTWH(at.dx - 2, at.dy + 1, 4, 9), const Radius.circular(2));
  canvas.drawRRect(tab, Paint()..color = BagStyle.silver);
  canvas.drawRRect(tab, Paint()
    ..color = BagStyle.silverDark
    ..style = PaintingStyle.stroke
    ..strokeWidth = .7);
}

void _dashed(Canvas canvas, Path path, Paint paint, double dash, double step) {
  for (final PathMetric m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += step) {
      canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
    }
  }
}
