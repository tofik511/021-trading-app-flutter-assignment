import 'package:flutter/foundation.dart';

import '../../core/constants/stock_master.dart';

/// A named, ordered set of stock symbols. Prices are never stored here.
@immutable
class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required Iterable<String> symbols,
    required this.createdAt,
    required this.updatedAt,
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;
  final List<String> symbols;
  final DateTime createdAt;
  final DateTime updatedAt;

  Watchlist copyWith({
    String? name,
    Iterable<String>? symbols,
    DateTime? updatedAt,
  }) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      symbols: symbols ?? this.symbols,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object> toJson() => {
        'id': id,
        'name': name,
        'symbols': symbols,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  /// Returns null if [json] is unusable. Unknown and repeated symbols are
  /// dropped.
  static Watchlist? tryFromJson(Object? json) {
    if (json case {
          'id': final String id,
          'name': final String name,
          'symbols': final List<Object?> symbols,
          'createdAt': final String createdAt,
          'updatedAt': final String updatedAt,
        }) {
      final created = DateTime.tryParse(createdAt);
      final updated = DateTime.tryParse(updatedAt);
      if (id.isEmpty || name.trim().isEmpty) return null;
      if (created == null || updated == null) return null;
      return Watchlist(
        id: id,
        name: name.trim(),
        // A set literal keeps first-seen order and removes repeats.
        symbols: <String>{
          for (final symbol in symbols)
            if (symbol is String && StockMaster.find(symbol) != null) symbol,
        },
        createdAt: created,
        updatedAt: updated,
      );
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Watchlist &&
          other.id == id &&
          other.name == name &&
          listEquals(other.symbols, symbols) &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, name, Object.hashAll(symbols), createdAt, updatedAt);

  @override
  String toString() => 'Watchlist($id, $name, $symbols)';
}
