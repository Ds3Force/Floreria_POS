import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class InventoryView extends StatefulWidget {
  const InventoryView({super.key, required this.store});
  final PosStore store;

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  String movementKindFilter = 'todos';
  String movementQuery = '';

  Future<void> _showAdjustDialog(BuildContext context, Product product) async {
    final qty = TextEditingController(text: '1');
    final note = TextEditingController();
    String kind = 'entrada';
    String? error;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text('Ajustar stock • ${product.name}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  items: const ['entrada', 'salida', 'merma']
                      .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                      .toList(),
                  onChanged: (value) =>
                      setLocal(() => kind = value ?? 'entrada'),
                  decoration: buildInput('Tipo de movimiento'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qty,
                  keyboardType: TextInputType.number,
                  decoration: buildInput('Cantidad'),
                ),
                const SizedBox(height: 12),
                TextField(controller: note, decoration: buildInput('Nota')),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final amount = int.tryParse(qty.text) ?? 0;
                if (amount <= 0) {
                  return setLocal(
                    () => error = 'La cantidad debe ser mayor a 0.',
                  );
                }
                await widget.store.adjustStock(
                  product: product,
                  quantity: amount,
                  kind: kind,
                  note: note.text.trim().isEmpty
                      ? 'Ajuste manual'
                      : note.text.trim(),
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                setState(() {});
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return buildPageScaffold(
      'Inventario',
      'Existencias claras y movimientos fáciles de revisar',
      FutureBuilder<List<StockMovement>>(
        future: widget.store.stockMovements(),
        builder: (context, snapshot) {
          final allMovements = snapshot.data ?? const <StockMovement>[];
          final movements = allMovements.where((m) {
            final matchesKind =
                movementKindFilter == 'todos' || m.kind == movementKindFilter;
            final q = movementQuery.trim().toLowerCase();
            final matchesQuery =
                q.isEmpty ||
                m.productName.toLowerCase().contains(q) ||
                m.note.toLowerCase().contains(q) ||
                m.kind.toLowerCase().contains(q);
            return matchesKind && matchesQuery;
          }).toList();

          return Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      buildSectionHeader(
                        context,
                        'Existencias actuales',
                        'Detecta rápido qué está sano, bajo o agotado.',
                      ),
                      const SizedBox(height: 16),
                      ...widget.store.products.map(
                        (product) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        buildStatusChip(
                                          context,
                                          product.stock <= 0
                                              ? 'Sin stock'
                                              : product.stock <=
                                                    product.minStock
                                              ? 'Stock bajo'
                                              : 'Stock estable',
                                          background: product.stock <= 0
                                              ? const Color(0xFFFFE7E3)
                                              : product.stock <=
                                                    product.minStock
                                              ? const Color(0xFFFFF3DE)
                                              : const Color(0xFFE8F7EC),
                                          foreground: product.stock <= 0
                                              ? const Color(0xFF9F2D20)
                                              : product.stock <=
                                                    product.minStock
                                              ? const Color(0xFF8A5A00)
                                              : const Color(0xFF215732),
                                        ),
                                        Text(product.category),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 180,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    minHeight: 10,
                                    value:
                                        (product.stock / (product.minStock * 3))
                                            .clamp(0, 1),
                                    backgroundColor: const Color(0xFFE9E3DD),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 80,
                                child: Text(
                                  '${product.stock} pzs',
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    color: product.stock <= product.minStock
                                        ? Colors.redAccent
                                        : Colors.black87,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: widget.store.canAdjustInventory
                                    ? () => _showAdjustDialog(context, product)
                                    : null,
                                tooltip: 'Ajustar stock',
                                icon: const Icon(Icons.tune),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      buildSectionHeader(
                        context,
                        'Movimientos recientes',
                        'Filtra entradas, salidas, mermas y ventas para revisar cambios.',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (value) =>
                                  setState(() => movementQuery = value),
                              decoration: buildInput(
                                'Buscar producto, nota o tipo',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 180,
                            child: DropdownButtonFormField<String>(
                              initialValue: movementKindFilter,
                              items:
                                  const [
                                        'todos',
                                        'entrada',
                                        'salida',
                                        'merma',
                                        'venta',
                                      ]
                                      .map(
                                        (k) => DropdownMenuItem(
                                          value: k,
                                          child: Text(k),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (value) => setState(
                                () => movementKindFilter = value ?? 'todos',
                              ),
                              decoration: buildInput('Tipo'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (movements.isEmpty)
                        const Text('Sin movimientos que coincidan.')
                      else
                        ...movements
                            .take(20)
                            .map(
                              (m) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text('${m.productName} • ${m.kind}'),
                                subtitle: Text(
                                  '${m.note} • ${DateFormat('dd/MM/yyyy HH:mm').format(m.createdAt)}',
                                ),
                                trailing: Text('${m.quantity} pzs'),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
