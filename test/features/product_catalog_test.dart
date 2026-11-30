import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendas_app/src/application/helpers/currency_helper.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vendas_app/src/data/repositories/order/order_repository.dart';
import 'package:vendas_app/src/data/repositories/product/product_repository.dart';
import 'package:vendas_app/src/features/cart/cart_viewmodel.dart';
import 'package:vendas_app/src/features/product/product_list_page.dart';
import 'package:vendas_app/src/features/product/product_viewmodel.dart';
import 'package:vendas_app/src/models/product_model.dart';

class MockOrderRepository extends Mock implements OrderRepository {}

/// Repositório em memória para que favoritar realmente altere o produto.
class InMemoryProductRepository implements ProductRepository {
  InMemoryProductRepository(this.items);

  final List<ProductModel> items;

  @override
  Future<List<ProductModel>> getAll() async => List.of(items);

  @override
  Future<void> add(ProductModel product) async => items.add(product);

  @override
  Future<void> update(ProductModel product) async {
    final i = items.indexWhere((p) => p.id == product.id);
    if (i != -1) items[i] = product;
  }

  @override
  Future<void> delete(String id) async => items.removeWhere((p) => p.id == id);
}

List<ProductModel> _seed() => [
  ProductModel(
    name: 'Teclado',
    price: 450,
    imageUrl: 'https://exemplo.invalido/teclado.png',
    category: 'Informática',
  ),
  ProductModel(name: 'Cadeira', price: 1200, imageUrl: '', category: 'Móveis'),
  ProductModel(
    name: 'Mouse',
    price: 250,
    imageUrl: 'https://exemplo.invalido/mouse.png',
    category: 'Informática',
  ),
];

void main() {
  late ProductViewModel productViewModel;
  late CartViewModel cartViewModel;

  Future<void> pumpCatalog(WidgetTester tester) async {
    productViewModel = ProductViewModel(InMemoryProductRepository(_seed()));
    cartViewModel = CartViewModel(MockOrderRepository());
    await productViewModel.loadProducts();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: productViewModel),
          ChangeNotifierProvider.value(value: cartViewModel),
        ],
        child: const MaterialApp(home: ProductListPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> gridNames() => productViewModel.products.map((p) => p.name).toList();

  group('ProductViewModel - ordenação', () {
    test('mantém a ordenação ao filtrar e ao favoritar', () async {
      final vm = ProductViewModel(InMemoryProductRepository(_seed()));
      await vm.loadProducts();

      vm.sortBy(ProductSortOption.priceDesc);
      expect(vm.products.map((p) => p.name), ['Cadeira', 'Teclado', 'Mouse']);

      await vm.toggleFavorite(vm.products.last.id);
      expect(vm.products.map((p) => p.name), ['Cadeira', 'Teclado', 'Mouse']);

      vm.filterByCategory('Informática');
      expect(vm.products.map((p) => p.name), ['Teclado', 'Mouse']);

      vm.sortBy(ProductSortOption.nameAsc);
      expect(vm.products.map((p) => p.name), ['Mouse', 'Teclado']);
    });
  });

  group('Catálogo em grade', () {
    testWidgets('mostra os produtos em GridView com nome e preço em reais', (tester) async {
      await pumpCatalog(tester);

      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('Teclado'), findsOneWidget);
      expect(find.text(CurrencyHelper.format(450)), findsOneWidget);
      expect(find.text(CurrencyHelper.format(1200)), findsOneWidget);
    });

    testWidgets('mostra alternativa visual quando a imagem não carrega', (tester) async {
      await pumpCatalog(tester);

      expect(find.text('Imagem indisponível'), findsNWidgets(2));
      expect(find.text('Sem imagem'), findsOneWidget);
    });

    testWidgets('tooltip de favorito descreve adicionar e remover', (tester) async {
      await pumpCatalog(tester);

      final add = find.byTooltip('Adicionar Teclado aos favoritos');
      expect(add, findsOneWidget);

      await tester.tap(add);
      await tester.pumpAndSettle();

      expect(productViewModel.products.first.isFavorite, isTrue);
      expect(find.byTooltip('Remover Teclado dos favoritos'), findsOneWidget);
      expect(find.byTooltip('Adicionar Teclado aos favoritos'), findsNothing);
    });

    testWidgets('adiciona ao carrinho pelo botão com tooltip', (tester) async {
      await pumpCatalog(tester);

      await tester.tap(find.byTooltip('Adicionar Mouse ao carrinho'));
      await tester.tap(find.byTooltip('Adicionar Mouse ao carrinho'));
      await tester.pump();

      expect(cartViewModel.items.single.product.name, 'Mouse');
      expect(cartViewModel.items.single.quantity, 2);
      expect(find.text('Mouse adicionado ao carrinho'), findsOneWidget);
    });

    testWidgets('filtro por categoria continua funcionando', (tester) async {
      await pumpCatalog(tester);

      await tester.tap(find.widgetWithText(FilterChip, 'Móveis'));
      await tester.pumpAndSettle();

      expect(gridNames(), ['Cadeira']);
      expect(find.text('Teclado'), findsNothing);
    });
  });

  group('Ordenação via SimpleDialog', () {
    testWidgets('ordena pela opção escolhida', (tester) async {
      await pumpCatalog(tester);

      await tester.tap(find.byTooltip('Ordenar produtos'));
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);

      await tester.tap(find.text('Menor preço'));
      await tester.pumpAndSettle();

      expect(find.byType(SimpleDialog), findsNothing);
      expect(gridNames(), ['Mouse', 'Teclado', 'Cadeira']);
    });

    testWidgets('fechar sem escolher mantém a ordem exibida', (tester) async {
      await pumpCatalog(tester);
      productViewModel.sortBy(ProductSortOption.nameDesc);
      await tester.pumpAndSettle();
      final before = gridNames();

      await tester.tap(find.byIcon(Icons.sort));
      await tester.pumpAndSettle();
      // Toca fora do diálogo (na barreira) para fechá-lo sem escolha.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byType(SimpleDialog), findsNothing);
      expect(gridNames(), before);
      expect(productViewModel.sortOption, ProductSortOption.nameDesc);
    });
  });
}
