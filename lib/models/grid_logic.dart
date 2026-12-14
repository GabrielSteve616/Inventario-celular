import 'dart:math' as math;

import 'inventory.dart';

/// Posição livre encontrada num compartimento. [rotated] indica que o item
/// só coube girado (largura e altura trocadas).
class Spot {
  const Spot(this.x, this.y, {this.rotated = false});
  final int x;
  final int y;
  final bool rotated;
}

/// Regras de encaixe da bolsa. Funções puras sobre [Bag]; não salvam nada.
abstract final class GridLogic {
  /// Verifica se um retângulo [w]×[h] cabe em ([x],[y]) do compartimento [c]
  /// sem sair da grade nem sobrepor outro item (ignorando [exceptId]).
  static bool canPlace(
    Bag bag,
    Compartment c,
    int x,
    int y,
    int w,
    int h, {
    String? exceptId,
  }) {
    if (x < 0 || y < 0 || w < 1 || h < 1) return false;
    if (x + w > c.cols || y + h > c.rows) return false;
    for (final it in bag.items) {
      if (!it.placed || it.compId != c.id || it.id == exceptId) continue;
      final ix = it.x!, iy = it.y!;
      if (x < ix + it.w && ix < x + w && y < iy + it.h && iy < y + h) {
        return false;
      }
    }
    return true;
  }

  /// Primeiro espaço livre do compartimento (de cima para baixo, da esquerda
  /// para a direita). Se [allowRotate], tenta também o item girado.
  static Spot? findSpot(
    Bag bag,
    Compartment c,
    int w,
    int h, {
    String? exceptId,
    bool allowRotate = true,
  }) {
    final s = _scan(bag, c, w, h, exceptId);
    if (s != null) return s;
    if (allowRotate && w != h) {
      final r = _scan(bag, c, h, w, exceptId);
      if (r != null) return Spot(r.x, r.y, rotated: true);
    }
    return null;
  }

  static Spot? _scan(Bag bag, Compartment c, int w, int h, String? exceptId) {
    for (var y = 0; y + h <= c.rows; y++) {
      for (var x = 0; x + w <= c.cols; x++) {
        if (canPlace(bag, c, x, y, w, h, exceptId: exceptId)) return Spot(x, y);
      }
    }
    return null;
  }

  /// Coloca o item no compartimento [c], no primeiro espaço livre.
  static bool placeIn(Bag bag, Compartment c, Item item) {
    final s = findSpot(bag, c, item.w, item.h, exceptId: item.id);
    if (s == null) return false;
    if (s.rotated) item.rotate();
    item
      ..compId = c.id
      ..x = s.x
      ..y = s.y;
    return true;
  }

  /// Ordem de tentativa: bolsos do tipo [prefer] primeiro, depois os demais
  /// na ordem da bolsa (base, zíperes, frontais, laterais).
  static List<Compartment> order(Bag bag, String? prefer) => [
    ...bag.compartments.where((c) => c.kind == prefer),
    ...bag.compartments.where((c) => c.kind != prefer),
  ];

  /// Coloca o item no primeiro compartimento com espaço. Sem espaço,
  /// deixa o item fora da bolsa e retorna falso.
  static bool placeAnywhere(Bag bag, Item item, {String? prefer}) {
    item.unplace();
    for (final c in order(bag, prefer)) {
      if (placeIn(bag, c, item)) return true;
    }
    return false;
  }

  /// Reorganiza cada compartimento (maiores primeiro) mantendo os itens no
  /// mesmo bolso; o que sobrar, e o que estava fora, vai para qualquer bolso
  /// livre. Retorna quantos itens ficaram fora por falta de espaço.
  static int autoPack(Bag bag) {
    final leftovers = bag.stashedItems.toList();
    for (final c in bag.compartments) {
      final mine = bag.itemsIn(c.id).toList()..sort(_bigFirst);
      for (final it in mine) {
        it.unplace();
      }
      for (final it in mine) {
        // Deita o item se o bolso for mais largo que alto.
        if ((c.cols >= c.rows) == (it.h > it.w)) it.rotate();
        if (!placeIn(bag, c, it)) leftovers.add(it);
      }
    }
    leftovers.sort(_bigFirst);
    var left = 0;
    for (final it in leftovers) {
      if (!placeAnywhere(bag, it)) left++;
    }
    return left;
  }

  static int _bigFirst(Item a, Item b) {
    final byArea = b.area.compareTo(a.area);
    if (byArea != 0) return byArea;
    return math.max(b.w, b.h).compareTo(math.max(a.w, a.h));
  }

  /// Depois de diminuir compartimentos, tira o que ficou fora dos limites
  /// ou sobreposto. Retorna quantos itens foram para fora da bolsa.
  static int fitToBounds(Bag bag) {
    var moved = 0;
    for (final c in bag.compartments) {
      final kept = <Item>[];
      for (final it in bag.itemsIn(c.id).toList()) {
        final fits =
            it.x! + it.w <= c.cols &&
            it.y! + it.h <= c.rows &&
            kept.every(
              (k) => !(it.x! < k.x! + k.w &&
                  k.x! < it.x! + it.w &&
                  it.y! < k.y! + k.h &&
                  k.y! < it.y! + it.h),
            );
        if (fits) {
          kept.add(it);
        } else {
          it.unplace();
          moved++;
        }
      }
    }
    return moved;
  }
}
