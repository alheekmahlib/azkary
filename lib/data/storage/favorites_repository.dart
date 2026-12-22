import 'package:get_storage/get_storage.dart';

/// عنصر في المفضلة / One favourite
///
/// يحمل إما معرّفاً في المحتوى، أو نص مفضلة قديمة لم يُعثر على مطابق لها.
/// Holds either a content id, or an old favourite no content matched.
class Favorite {
  const Favorite(this.key, {this.categoryId, this.legacy});

  factory Favorite.fromJson(Map<String, dynamic> json) => Favorite(
        json['key'] as String,
        categoryId: json['category'] as String?,
        legacy: (json['legacy'] as Map?)?.cast<String, dynamic>(),
      );

  /// معرّف الذكر، أو `legacy-n` لما لم يطابق / Content id, or `legacy-n`
  final String key;

  /// الباب الذي أُضيف منه / The category it was added from
  final String? categoryId;

  final Map<String, dynamic>? legacy;

  Map<String, dynamic> toJson() => {
        'key': key,
        if (categoryId != null) 'category': categoryId,
        if (legacy != null) 'legacy': legacy,
      };
}

/// تخزين المفضلة بالمعرّف / Favourites stored by id
class FavoritesRepository {
  FavoritesRepository([GetStorage? box]) : _box = box ?? GetStorage();

  static const String _storageKey = 'favorites_v2';

  final GetStorage _box;

  List<Favorite> read() => [
        for (final json in _box.read<List<dynamic>>(_storageKey) ?? const [])
          Favorite.fromJson((json as Map).cast<String, dynamic>()),
      ];

  Future<void> write(List<Favorite> favorites) =>
      _box.write(_storageKey, [for (final f in favorites) f.toJson()]);

  /// يعيد false إن كان محفوظاً من قبل / False when it was already saved
  Future<bool> add(Favorite favorite) async {
    final all = read();
    if (all.any((f) => f.key == favorite.key)) return false;
    await write([...all, favorite]);
    return true;
  }

  Future<void> remove(String key) =>
      write(read().where((f) => f.key != key).toList());
}
