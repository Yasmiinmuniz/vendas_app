import 'package:vendas_app/src/data/database/app_database.dart';
import 'package:vendas_app/src/models/client_model.dart';
import 'client_local_datasource.dart';

class ClientSqliteLocalDatasource implements ClientLocalDatasource {
  final AppDatabase _appDatabase;

  ClientSqliteLocalDatasource(this._appDatabase);

  static const _table = AppDatabase.clientsTable;

  @override
  Future<List<ClientModel>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, orderBy: 'rowid');
    return rows.map(_fromMap).toList();
  }

  @override
  Future<void> add(ClientModel client) async {
    final db = await _appDatabase.database;
    await db.insert(_table, _toMap(client));
  }

  @override
  Future<void> update(ClientModel client) async {
    final db = await _appDatabase.database;
    await db.update(_table, _toMap(client), where: 'id = ?', whereArgs: [client.id]);
  }

  @override
  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toMap(ClientModel client) => {
    'id': client.id,
    'name': client.name,
    'email': client.email,
    'phone': client.phone,
  };

  static ClientModel _fromMap(Map<String, Object?> row) => ClientModel(
    id: row['id'] as String,
    name: row['name'] as String,
    email: row['email'] as String,
    phone: row['phone'] as String,
  );
}
