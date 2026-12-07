import 'package:vendas_app/src/data/database/app_database.dart';
import 'package:vendas_app/src/models/product_model.dart';
import 'product_local_datasource.dart';

class ProductSqliteLocalDatasource implements ProductLocalDatasource {
  final AppDatabase _appDatabase;

  ProductSqliteLocalDatasource(this._appDatabase);

  static const _table = AppDatabase.productsTable;

  @override
  Future<List<ProductModel>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, orderBy: 'rowid');
    return rows.map(_fromMap).toList();
  }

  @override
  Future<void> add(ProductModel product) async {
    final db = await _appDatabase.database;
    await db.insert(_table, _toMap(product));
  }

  @override
  Future<void> update(ProductModel product) async {
    final db = await _appDatabase.database;
    await db.update(_table, _toMap(product), where: 'id = ?', whereArgs: [product.id]);
  }

  @override
  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toMap(ProductModel product) => {
    'id': product.id,
    'name': product.name,
    'price': product.price,
    'image_url': product.imageUrl,
    'category': product.category,
    'is_favorite': product.isFavorite ? 1 : 0,
  };

  static ProductModel _fromMap(Map<String, Object?> row) => ProductModel(
    id: row['id'] as String,
    name: row['name'] as String,
    price: (row['price'] as num).toDouble(),
    imageUrl: row['image_url'] as String,
    category: row['category'] as String,
    isFavorite: row['is_favorite'] == 1,
  );
}
