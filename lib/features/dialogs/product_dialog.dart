import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';
import 'validators.dart';

Future<void> showProductDialog(
  BuildContext context,
  PosStore store, {
  Product? initial,
}) async {
  final name = TextEditingController(text: initial?.name ?? '');
  final category = TextEditingController(text: initial?.category ?? '');
  final price = TextEditingController(text: initial?.price.toString() ?? '');
  final stock = TextEditingController(text: initial?.stock.toString() ?? '');
  final minStock = TextEditingController(
    text: initial?.minStock.toString() ?? '5',
  );
  String? error;

  await showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: Text(initial == null ? 'Nuevo producto' : 'Editar producto'),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: buildInput('Nombre')),
              const SizedBox(height: 12),
              TextField(
                controller: category,
                decoration: buildInput('Categoría'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: buildInput('Precio'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stock,
                keyboardType: TextInputType.number,
                decoration: buildInput('Stock'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: minStock,
                keyboardType: TextInputType.number,
                decoration: buildInput('Stock mínimo'),
              ),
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
              if (!validateText(name.text, min: 2)) {
                return setLocal(
                  () => error = 'Ponle un nombre válido al producto.',
                );
              }
              if (!validateText(category.text, min: 2)) {
                return setLocal(
                  () => error = 'La categoría necesita al menos 2 caracteres.',
                );
              }
              if (!validateMoney(price.text)) {
                return setLocal(
                  () => error = 'El precio debe ser un número válido.',
                );
              }
              if (!validateInt(stock.text)) {
                return setLocal(() => error = 'El stock debe ser 0 o mayor.');
              }
              if (!validateInt(minStock.text)) {
                return setLocal(
                  () => error = 'El stock mínimo debe ser 0 o mayor.',
                );
              }
              final product = Product(
                id:
                    initial?.id ??
                    'PROD-${DateTime.now().millisecondsSinceEpoch}',
                name: name.text.trim(),
                category: category.text.trim(),
                price: double.tryParse(price.text) ?? 0,
                stock: int.tryParse(stock.text) ?? 0,
                minStock: int.tryParse(minStock.text) ?? 5,
                iconCodePoint:
                    initial?.iconCodePoint ?? Icons.local_florist.codePoint,
              );
              initial == null
                  ? await store.addProduct(product)
                  : await store.updateProduct(product);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}
