import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

/// Ponto único de acesso ao banco SQLite do aplicativo.
///
/// O banco é aberto sob demanda (na primeira consulta) e criado com o esquema
/// e os dados iniciais na primeira execução do app.
class AppDatabase {
  static const databaseName = 'vendas_app.db';
  static const databaseVersion = 1;

  static const clientsTable = 'clients';
  static const categoriesTable = 'categories';
  static const productsTable = 'products';
  static const ordersTable = 'orders';
  static const orderItemsTable = 'order_items';

  final DatabaseFactory? _factory;
  final String? _path;
  Future<Database>? _database;

  /// [factory] e [path] permitem usar outro motor/arquivo (por exemplo, nos testes).
  AppDatabase({DatabaseFactory? factory, String? path}) : _factory = factory, _path = path;

  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final path = _path ?? p.join(await factory.getDatabasesPath(), databaseName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seed(db);
        },
      ),
    );
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null) await (await db).close();
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE $clientsTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $categoriesTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $productsTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        image_url TEXT NOT NULL,
        category TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // O pedido guarda uma cópia dos dados do cliente no momento da venda,
    // para continuar recuperável mesmo que o cadastro do cliente mude ou seja excluído.
    await db.execute('''
      CREATE TABLE $ordersTable (
        id TEXT PRIMARY KEY,
        client_id TEXT NOT NULL,
        client_name TEXT NOT NULL,
        client_email TEXT NOT NULL,
        client_phone TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    // Cada item guarda o produto como era na venda (inclusive o preço unitário),
    // o que permite recalcular o total do pedido sem depender do catálogo atual.
    await db.execute('''
      CREATE TABLE $orderItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id TEXT NOT NULL REFERENCES $ordersTable(id) ON DELETE CASCADE,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        unit_price REAL NOT NULL,
        image_url TEXT NOT NULL,
        category TEXT NOT NULL,
        quantity INTEGER NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_order_items_order_id ON $orderItemsTable(order_id)');
  }

  /// Dados iniciais (os mesmos que existiam nas fontes em memória).
  static Future<void> _seed(Database db) async {
    const uuid = Uuid();
    final batch = db.batch();

    for (final category in ['Informática', 'Móveis', 'Geral']) {
      batch.insert(categoriesTable, {'id': uuid.v4(), 'name': category});
    }

    batch.insert(clientsTable, {
      'id': uuid.v4(),
      'name': 'João Silva',
      'email': 'joao.silva@example.com',
      'phone': '11999999999',
    });
    batch.insert(clientsTable, {
      'id': uuid.v4(),
      'name': 'Maria Souza',
      'email': 'maria.souza@example.com',
      'phone': '21988888888',
    });

    const products = [
      (
        'Notebook',
        2500.0,
        'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?q=80&w=600&auto=format&fit=crop',
        'Informática',
      ),
      (
        'Cadeira',
        80.0,
        'https://images.unsplash.com/photo-1505843490538-5133c6c7d0e1?q=80&w=600&auto=format&fit=crop',
        'Móveis',
      ),
      (
        'Teclado Mecânico',
        150.0,
        'https://images.unsplash.com/photo-1595225476474-87563907a212?q=80&w=600&auto=format&fit=crop',
        'Informática',
      ),
      (
        'Monitor 24" Full HD',
        500.0,
        'https://images.unsplash.com/photo-1527443224154-c4a3942d3acf?q=80&w=600&auto=format&fit=crop',
        'Informática',
      ),
      (
        'Mouse Sem Fio',
        50.0,
        'https://images.unsplash.com/photo-1527864550417-7fd91fc51a46?q=80&w=600&auto=format&fit=crop',
        'Informática',
      ),
    ];
    for (final (name, price, imageUrl, category) in products) {
      batch.insert(productsTable, {
        'id': uuid.v4(),
        'name': name,
        'price': price,
        'image_url': imageUrl,
        'category': category,
        'is_favorite': 0,
      });
    }

    await batch.commit(noResult: true);
  }
}
