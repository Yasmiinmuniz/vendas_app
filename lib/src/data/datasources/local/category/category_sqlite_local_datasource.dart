import 'package:vendas_app/src/data/database/app_database.dart';
import 'package:vendas_app/src/models/category_model.dart';
import 'category_local_datasource.dart';

class CategorySqliteLocalDatasource implements CategoryLocalDatasource {
  final AppDatabase _appDatabase;

  CategorySqliteLocalDatasource(this._appDatabase);

  static const _table = AppDatabase.categoriesTable;

  @override
  Future<List<CategoryModel>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, orderBy: 'rowid');
    return rows.map(_fromMap).toList();
  }

  @override
  Future<void> add(CategoryModel category) async {
    final db = await _appDatabase.database;
    await db.insert(_table, _toMap(category));
  }

  @override
  Future<void> update(CategoryModel category) async {
    final db = await _appDatabase.database;
    await db.update(_table, _toMap(category), where: 'id = ?', whereArgs: [category.id]);
  }

  @override
  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toMap(CategoryModel category) => {
    'id': category.id,
    'name': category.name,
  };

  static CategoryModel _fromMap(Map<String, Object?> row) => CategoryModel(
    id: row['id'] as String,
    name: row['name'] as String,
  );
}
