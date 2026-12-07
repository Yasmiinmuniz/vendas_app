import 'package:sqflite/sqflite.dart';
import 'package:vendas_app/src/data/database/app_database.dart';
import 'package:vendas_app/src/models/client_model.dart';
import 'package:vendas_app/src/models/order_model.dart';
import 'package:vendas_app/src/models/product_model.dart';
import 'order_local_datasource.dart';

/// Persiste pedidos em duas tabelas: `orders` (cabeçalho com cliente e data)
/// e `order_items` (produto, preço unitário e quantidade de cada item).
class OrderSqliteLocalDatasource implements OrderLocalDatasource {
  final AppDatabase _appDatabase;

  OrderSqliteLocalDatasource(this._appDatabase);

  static const _orders = AppDatabase.ordersTable;
  static const _items = AppDatabase.orderItemsTable;

  @override
  Future<List<OrderModel>> getAll() async {
    final db = await _appDatabase.database;
    final orderRows = await db.query(_orders, orderBy: 'date, rowid');
    final itemRows = await db.query(_items, orderBy: 'id');

    final itemsByOrder = <String, List<OrderItem>>{};
    for (final row in itemRows) {
      itemsByOrder.putIfAbsent(row['order_id'] as String, () => []).add(_itemFromMap(row));
    }

    return orderRows.map((row) {
      final id = row['id'] as String;
      return OrderModel(
        id: id,
        client: ClientModel(
          id: row['client_id'] as String,
          name: row['client_name'] as String,
          email: row['client_email'] as String,
          phone: row['client_phone'] as String,
        ),
        items: itemsByOrder[id] ?? [],
        date: DateTime.parse(row['date'] as String),
      );
    }).toList();
  }

  @override
  Future<void> add(OrderModel order) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.insert(_orders, _orderToMap(order));
      await _insertItems(txn, order);
    });
  }

  @override
  Future<void> update(OrderModel order) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final updated = await txn.update(_orders, _orderToMap(order), where: 'id = ?', whereArgs: [order.id]);
      if (updated == 0) return;
      await txn.delete(_items, where: 'order_id = ?', whereArgs: [order.id]);
      await _insertItems(txn, order);
    });
  }

  @override
  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    // Os itens são removidos em cascata (ON DELETE CASCADE).
    await db.delete(_orders, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> _insertItems(Transaction txn, OrderModel order) async {
    final batch = txn.batch();
    for (final item in order.items) {
      batch.insert(_items, {
        'order_id': order.id,
        'product_id': item.product.id,
        'product_name': item.product.name,
        'unit_price': item.product.price,
        'image_url': item.product.imageUrl,
        'category': item.product.category,
        'quantity': item.quantity,
      });
    }
    await batch.commit(noResult: true);
  }

  static Map<String, Object?> _orderToMap(OrderModel order) => {
    'id': order.id,
    'client_id': order.client.id,
    'client_name': order.client.name,
    'client_email': order.client.email,
    'client_phone': order.client.phone,
    'date': order.date.toIso8601String(),
  };

  static OrderItem _itemFromMap(Map<String, Object?> row) => OrderItem(
    product: ProductModel(
      id: row['product_id'] as String,
      name: row['product_name'] as String,
      price: (row['unit_price'] as num).toDouble(),
      imageUrl: row['image_url'] as String,
      category: row['category'] as String,
    ),
    quantity: row['quantity'] as int,
  );
}
