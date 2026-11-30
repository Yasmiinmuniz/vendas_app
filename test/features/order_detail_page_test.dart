import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendas_app/src/application/helpers/currency_helper.dart';
import 'package:vendas_app/src/features/order/order_detail_page.dart';
import 'package:vendas_app/src/models/client_model.dart';
import 'package:vendas_app/src/models/order_model.dart';
import 'package:vendas_app/src/models/product_model.dart';

void main() {
  final order = OrderModel(
    client: ClientModel(
      name: 'Ana Silva',
      email: 'ana@email.com',
      phone: '(11) 99999-0000',
    ),
    items: [
      OrderItem(
        product: ProductModel(name: 'Mouse Sem Fio', price: 250, imageUrl: ''),
        quantity: 3,
      ),
      OrderItem(
        product: ProductModel(
          name: 'Notebook Pro 15',
          price: 8500,
          imageUrl: '',
        ),
        quantity: 1,
      ),
    ],
  );

  Future<void> pumpDetail(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (_) => MaterialPageRoute(
          settings: RouteSettings(arguments: order),
          builder: (_) => const OrderDetailPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('apresenta os itens em DataTable com valores em reais', (tester) async {
    await pumpDetail(tester);

    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.columns.length, 4);
    expect(table.rows.length, 2);

    for (final header in ['Produto', 'Qtd.', 'Preço unit.', 'Subtotal']) {
      expect(find.text(header), findsOneWidget);
    }

    // Item com quantidade maior que um: 3 x R$ 250,00 = R$ 750,00.
    expect(find.text('3'), findsOneWidget);
    expect(find.text(CurrencyHelper.format(250)), findsOneWidget);
    expect(find.text(CurrencyHelper.format(750)), findsOneWidget);

    // R$ 8.500,00 aparece como preço unitário e como subtotal.
    expect(find.text(CurrencyHelper.format(8500)), findsNWidgets(2));

    // Total geral: 750 + 8500.
    expect(find.text(CurrencyHelper.format(9250)), findsOneWidget);
  });

  testWidgets('em tela estreita a tabela rola sem cortar colunas', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpDetail(tester);

    expect(tester.takeException(), isNull);
    final horizontal = find.ancestor(
      of: find.byType(DataTable),
      matching: find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
    );
    expect(horizontal, findsOneWidget);

    // A coluna Subtotal pode ser alcançada rolando a tabela.
    await tester.drag(horizontal, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text(CurrencyHelper.format(750)).hitTestable(), findsOneWidget);
  });
}
