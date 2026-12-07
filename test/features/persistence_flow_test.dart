import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vendas_app/src/data/database/app_database.dart';
import 'package:vendas_app/src/data/datasources/local/category/category_sqlite_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/client/client_sqlite_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/order/order_sqlite_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/product/product_sqlite_local_datasource.dart';
import 'package:vendas_app/src/data/repositories/category/category_repository_impl.dart';
import 'package:vendas_app/src/data/repositories/client/client_repository_impl.dart';
import 'package:vendas_app/src/data/repositories/order/order_repository_impl.dart';
import 'package:vendas_app/src/data/repositories/product/product_repository_impl.dart';
import 'package:vendas_app/src/features/cart/cart_viewmodel.dart';
import 'package:vendas_app/src/features/category/category_viewmodel.dart';
import 'package:vendas_app/src/features/client/client_viewmodel.dart';
import 'package:vendas_app/src/features/order/order_viewmodel.dart';
import 'package:vendas_app/src/features/product/product_viewmodel.dart';
import 'package:vendas_app/src/models/client_model.dart';
import 'package:vendas_app/src/models/product_model.dart';

/// Monta a mesma cadeia usada pelo app (datasource SQLite -> repositório -> view model).
class _AppSession {
  _AppSession(AppDatabase db)
    : clients = ClientViewModel(ClientRepositoryImpl(ClientSqliteLocalDatasource(db))),
      categories = CategoryViewModel(CategoryRepositoryImpl(CategorySqliteLocalDatasource(db))),
      products = ProductViewModel(ProductRepositoryImpl(ProductSqliteLocalDatasource(db))),
      orders = OrderViewModel(OrderRepositoryImpl(OrderSqliteLocalDatasource(db))),
      cart = CartViewModel(OrderRepositoryImpl(OrderSqliteLocalDatasource(db)));

  final ClientViewModel clients;
  final CategoryViewModel categories;
  final ProductViewModel products;
  final OrderViewModel orders;
  final CartViewModel cart;

  Future<void> load() async {
    await clients.loadClients();
    await categories.loadCategories();
    await products.loadProducts();
    await orders.loadOrders();
  }
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('vendas_app_flow_test');
    dbPath = p.join(tempDir.path, AppDatabase.databaseName);
  });

  tearDown(() => tempDir.delete(recursive: true));

  test('cadastros e venda finalizada continuam disponíveis após reabrir o app', () async {
    // Primeira "execução" do app
    var db = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    var session = _AppSession(db);
    await session.load();

    await session.clients.addClient(ClientModel(name: 'Ana Lima', email: 'ana@example.com', phone: '81977777777'));
    await session.categories.addCategory('Eletrônicos');
    await session.products.addProduct(
      ProductModel(name: 'Headset', price: 200.0, imageUrl: 'https://example.com/h.png', category: 'Eletrônicos'),
    );
    await session.products.toggleFavorite(session.products.products.first.id); // Notebook favoritado

    final ana = session.clients.clients.last;
    final headset = session.products.products.last;
    final cadeira = session.products.products.firstWhere((prod) => prod.name == 'Cadeira');

    session.cart
      ..selectClient(ana)
      ..addToCart(headset)
      ..addToCart(headset)
      ..addToCart(cadeira);
    final order = await session.cart.checkout();

    final joao = session.clients.clients.first;
    await session.clients.updateClient(joao.copyWith(phone: '11900000000'));
    await session.clients.deleteClient(session.clients.clients[1].id); // Maria
    await db.close();

    // Reabertura do app
    db = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    session = _AppSession(db);
    await session.load();

    expect(session.clients.clients.map((c) => c.name), ['João Silva', 'Ana Lima']);
    expect(session.clients.clients.first.phone, '11900000000');
    expect(session.categories.categories.map((c) => c.name), contains('Eletrônicos'));
    expect(session.products.products.map((prod) => prod.name), contains('Headset'));
    expect(session.products.products.first.isFavorite, isTrue);

    final savedOrder = session.orders.orders.single;
    expect(savedOrder.id, order.id);
    expect(savedOrder.client.name, 'Ana Lima');
    expect(savedOrder.date, order.date);
    expect({for (final item in savedOrder.items) item.product.name: item.quantity}, {'Headset': 2, 'Cadeira': 1});
    expect(savedOrder.totalAmount, 480.0);

    await db.close();
  });
}
