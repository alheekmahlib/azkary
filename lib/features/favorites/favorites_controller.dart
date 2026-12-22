import 'package:get/get.dart';

import '../../data/storage/favorites_repository.dart';
import '../reader/reading_session.dart';

/// المفضلة: زر واحد للإضافة والإزالة / One button adds and removes
class FavoritesController extends GetxController {
  FavoritesController(this._repository);

  static FavoritesController get instance => Get.find<FavoritesController>();

  final FavoritesRepository _repository;
  late final RxList<Favorite> all = _repository.read().obs;

  bool contains(String id) => all.any((f) => f.key == id);

  Future<void> toggle(ReadingItem item) async {
    final index = all.indexWhere((f) => f.key == item.id);
    index >= 0
        ? all.removeAt(index)
        : all.add(Favorite(item.id, categoryId: item.categoryId));
    await _repository.write(all);
  }

  /// يعيد ما أُزيل إلى موضعه / Puts a removed favourite back in its place
  Future<void> restore(int index, Favorite favorite) async {
    if (contains(favorite.key)) return;
    all.insert(index.clamp(0, all.length), favorite);
    await _repository.write(all);
  }
}
