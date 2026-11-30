import 'package:flutter/material.dart';
import 'package:vendas_app/src/application/helpers/currency_helper.dart';
import 'package:vendas_app/src/models/order_model.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Pegando o pedido passado via argumentos de rota
    final order = ModalRoute.of(context)!.settings.arguments as OrderModel;
    final theme = Theme.of(context);
    const sectionStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.bold);

    return Scaffold(
      appBar: AppBar(
        title: Text('Pedido #${order.id.substring(0, 8)}'),
        backgroundColor: theme.colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Informações do Cliente', style: sectionStyle),
            const SizedBox(height: 8),
            Text('Nome: ${order.client.name}'),
            Text('E-mail: ${order.client.email}'),
            Text('Telefone: ${order.client.phone}'),
            const Divider(height: 32),
            const Text('Itens do Pedido', style: sectionStyle),
            const SizedBox(height: 8),
            OrderItemsTable(items: order.items),
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text('Valor Total Geral:', style: sectionStyle),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyHelper.format(order.totalAmount),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Tabela com os itens do pedido: produto, quantidade, preço unitário e
/// subtotal, com valores em reais.
///
/// Em telas estreitas a tabela rola na horizontal, para que nenhuma coluna
/// seja cortada; em telas largas ela ocupa toda a largura disponível.
class OrderItemsTable extends StatelessWidget {
  const OrderItemsTable({super.key, required this.items});

  final List<OrderItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Scrollbar(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(
                    colors.primaryContainer,
                  ),
                  headingTextStyle: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.onPrimaryContainer,
                  ),
                  columnSpacing: 20,
                  horizontalMargin: 12,
                  columns: const [
                    DataColumn(label: Text('Produto')),
                    DataColumn(
                      label: Text('Qtd.'),
                      numeric: true,
                      tooltip: 'Quantidade',
                    ),
                    DataColumn(
                      label: Text('Preço unit.'),
                      numeric: true,
                      tooltip: 'Preço unitário',
                    ),
                    DataColumn(label: Text('Subtotal'), numeric: true),
                  ],
                  rows: [
                    for (final item in items)
                      DataRow(
                        cells: [
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: Tooltip(
                                message: item.product.name,
                                child: Text(
                                  item.product.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                          DataCell(Text('${item.quantity}')),
                          DataCell(
                            Text(CurrencyHelper.format(item.product.price)),
                          ),
                          DataCell(
                            Text(
                              CurrencyHelper.format(item.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
