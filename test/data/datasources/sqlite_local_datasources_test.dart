import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vendas_app/src/data/database/app_database.dart';
import 'package:vendas_app/src/data/datasources/local/category/category_sqlite_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/client/client_sqlite_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/order/order_sqlite_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/product/product_sqlite_local_datasource.dart';
import 'package:vendas_app/src/models/category_model.dart';
import 'package:vendas_app/src/models/client_model.dart';
import 'package:vendas_app/src/models/order_model.dart';
import 'package:vendas_app/src/models/product_model.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase database;

  AppDatabase openDatabase() => AppDatabase(factory: databaseFactoryFfi, path: dbPath);

  /// Simula fechar e reabrir o aplicativo: fecha o banco e abre uma nova
  /// instância apontando para o mesmo arquivo.
  Future<AppDatabase> reopen() async {
    await database.close();
    database = openDatabase();
    return database;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('vendas_app_db_test');
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
    database = openDatabase();
  });

  tearDown(() async {
    await database.close();
    await tempDir.delete(recursive: true);
  });

  group('Primeira execução', () {
    test('cria o banco com os dados iniciais', () async {
      expect((await ClientSqliteLocalDatasource(database).getAll()).map((c) => c.name), [
        'João Silva',
        'Maria Souza',
      ]);
      expect((await CategorySqliteLocalDatasource(database).getAll()).map((c) => c.name), [
        'Informática',
        'Móveis',
        'Geral',
      ]);
      expect(await ProductSqliteLocalDatasource(database).getAll(), hasLength(5));
      expect(await OrderSqliteLocalDatasource(database).getAll(), isEmpty);
    });

    test('não duplica os dados iniciais ao reabrir', () async {
      await ProductSqliteLocalDatasource(database).getAll();
      await reopen();
      expect(await ProductSqliteLocalDatasource(database).getAll(), hasLength(5));
    });
  });

  group('ClientSqliteLocalDatasource', () {
    test('cadastro, atualização e exclusão persistem após reabrir', () async {
      final ds = ClientSqliteLocalDatasource(database);
      final initial = await ds.getAll();
      final novo = ClientModel(name: 'Ana Lima', email: 'ana@example.com', phone: '81977777777');

      await ds.add(novo);
      await ds.update(initial.first.copyWith(name: 'João Silva Jr.'));
      await ds.delete(initial.last.id);

      final clients = await ClientSqliteLocalDatasource(await reopen()).getAll();
      expect(clients.map((c) => c.name), ['João Silva Jr.', 'Ana Lima']);
      final ana = clients.last;
      expect(ana.id, novo.id);
      expect(ana.email, 'ana@example.com');
      expect(ana.phone, '81977777777');
    });
  });

  group('CategorySqliteLocalDatasource', () {
    test('cadastro, atualização e exclusão persistem após reabrir', () async {
      final ds = CategorySqliteLocalDatasource(database);
      final initial = await ds.getAll();

      await ds.add(CategoryModel(name: 'Eletrônicos'));
      await ds.update(initial[1].copyWith(name: 'Mobiliário'));
      await ds.delete(initial[2].id);

      final categories = await CategorySqliteLocalDatasource(await reopen()).getAll();
      expect(categories.map((c) => c.name), ['Informática', 'Mobiliário', 'Eletrônicos']);
    });
  });

  group('ProductSqliteLocalDatasource', () {
    test('cadastro, atualização e exclusão persistem após reabrir', () async {
      final ds = ProductSqliteLocalDatasource(database);
      final initial = await ds.getAll();
      final novo = ProductModel(
        name: 'Headset',
        price: 199.9,
        imageUrl: 'https://example.com/headset.png',
        category: 'Informática',
      );

      await ds.add(novo);
      await ds.update(initial.first.copyWith(price: 2299.0, isFavorite: true));
      await ds.delete(initial[1].id);

      final products = await ProductSqliteLocalDatasource(await reopen()).getAll();
      expect(products, hasLength(5));
      expect(products.any((prod) => prod.id == initial[1].id), isFalse);

      final notebook = products.first;
      expect(notebook.price, 2299.0);
      expect(notebook.isFavorite, isTrue);

      final headset = products.last;
      expect(headset.id, novo.id);
      expect(headset.name, 'Headset');
      expect(headset.price, 199.9);
      expect(headset.imageUrl, 'https://example.com/headset.png');
      expect(headset.category, 'Informática');
      expect(headset.isFavorite, isFalse);
    });
  });

  group('OrderSqliteLocalDatasource', () {
    test('recupera cliente, data, produtos, quantidades e total após reabrir', () async {
      final clients = await ClientSqliteLocalDatasource(database).getAll();
      final products = await ProductSqliteLocalDatasource(database).getAll();
      final date = DateTime(2026, 12, 7, 14, 30);
      final order = OrderModel(
        client: clients.first,
        date: date,
        items: [
          OrderItem(product: products[0], quantity: 1), // 2500
          OrderItem(product: products[4], quantity: 3), // 3 x 50
        ],
      );

      await OrderSqliteLocalDatasource(database).add(order);

      final orders = await OrderSqliteLocalDatasource(await reopen()).getAll();
      expect(orders, hasLength(1));
      final saved = orders.single;
      expect(saved.id, order.id);
      expect(saved.client.id, clients.first.id);
      expect(saved.client.name, 'João Silva');
      expect(saved.date, date);
      expect(saved.items.map((i) => (i.product.id, i.product.name, i.product.price, i.quantity)), [
        (products[0].id, 'Notebook', 2500.0, 1),
        (products[4].id, 'Mouse Sem Fio', 50.0, 3),
      ]);
      expect(saved.totalAmount, 2650.0);
    });

    test('pedido mantém os valores da venda mesmo se o produto/cliente mudar depois', () async {
      final clientDs = ClientSqliteLocalDatasource(database);
      final productDs = ProductSqliteLocalDatasource(database);
      final client = (await clientDs.getAll()).first;
      final product = (await productDs.getAll()).first;

      await OrderSqliteLocalDatasource(
        database,
      ).add(
        OrderModel(
          client: client,
          items: [OrderItem(product: product, quantity: 2)],
        ),
      );

      await productDs.update(product.copyWith(price: 9999.0));
      await clientDs.delete(client.id);

      final saved = (await OrderSqliteLocalDatasource(await reopen()).getAll()).single;
      expect(saved.client.name, client.name);
      expect(saved.items.single.product.price, 2500.0);
      expect(saved.totalAmount, 5000.0);
    });

    test('atualização e exclusão de pedidos persistem após reabrir', () async {
      final client = (await ClientSqliteLocalDatasource(database).getAll()).first;
      final products = await ProductSqliteLocalDatasource(database).getAll();
      final ds = OrderSqliteLocalDatasource(database);

      final first = OrderModel(
        client: client,
        items: [OrderItem(product: products[0], quantity: 1)],
      );
      final second = OrderModel(
        client: client,
        items: [OrderItem(product: products[1], quantity: 1)],
      );
      await ds.add(first);
      await ds.add(second);

      await ds.update(first.copyWith(items: [OrderItem(product: products[2], quantity: 4)]));
      await ds.delete(second.id);

      final reopened = await reopen();
      final orders = await OrderSqliteLocalDatasource(reopened).getAll();
      expect(orders.map((o) => o.id), [first.id]);
      expect(orders.single.items.single.product.name, 'Teclado Mecânico');
      expect(orders.single.items.single.quantity, 4);
      expect(orders.single.totalAmount, 600.0);

      // Os itens do pedido excluído foram removidos em cascata.
      final db = await reopened.database;
      final orphanItems = await db.query(AppDatabase.orderItemsTable, where: 'order_id = ?', whereArgs: [second.id]);
      expect(orphanItems, isEmpty);
    });
  });
}
