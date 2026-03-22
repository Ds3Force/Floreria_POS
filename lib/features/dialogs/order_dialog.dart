import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';
import 'validators.dart';

Future<void> showOrderDialog(
  BuildContext context,
  PosStore store, {
  FlowerOrder? initial,
}) async {
  if (store.customers.isEmpty) return;
  Customer selectedCustomer = store.customers.firstWhere(
    (c) => c.name == initial?.customer,
    orElse: () => store.customers.first,
  );
  final description = TextEditingController(text: initial?.description ?? '');
  final total = TextEditingController(text: initial?.total.toString() ?? '');
  final advance = TextEditingController(
    text: initial?.advancePayment.toString() ?? '',
  );
  DateTime delivery =
      initial?.deliveryDate ?? DateTime.now().add(const Duration(hours: 4));
  String status = initial?.status ?? 'Confirmado';
  String? error;

  await showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: Text(initial == null ? 'Nuevo pedido' : 'Editar pedido'),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Customer>(
                initialValue: selectedCustomer,
                items: store.customers
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                    .toList(),
                onChanged: (value) => setLocal(
                  () => selectedCustomer = value ?? selectedCustomer,
                ),
                decoration: buildInput('Cliente'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                decoration: buildInput('Descripción'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: total,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: buildInput('Total'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: advance,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: buildInput('Anticipo'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: status,
                items:
                    const ['Confirmado', 'En preparación', 'Listo', 'Entregado']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                onChanged: (value) => setLocal(() => status = value ?? status),
                decoration: buildInput('Estado'),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Fecha de entrega'),
                subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(delivery)),
                trailing: OutlinedButton(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 1),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      initialDate: delivery,
                    );
                    if (date == null || !context.mounted) return;
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(delivery),
                    );
                    if (time == null) return;
                    setLocal(
                      () => delivery = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time.hour,
                        time.minute,
                      ),
                    );
                  },
                  child: const Text('Elegir'),
                ),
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
              if (!validateText(description.text, min: 4)) {
                return setLocal(
                  () => error = 'Describe mejor el arreglo o pedido.',
                );
              }
              if (!validateMoney(total.text)) {
                return setLocal(() => error = 'El total debe ser válido.');
              }
              if (!validateMoney(advance.text)) {
                return setLocal(() => error = 'El anticipo debe ser válido.');
              }
              final order = FlowerOrder(
                id:
                    initial?.id ??
                    'PED-${DateTime.now().millisecondsSinceEpoch}',
                customer: selectedCustomer.name,
                deliveryDate: delivery,
                status: status,
                description: description.text.trim(),
                total: double.tryParse(total.text) ?? 0,
                advancePayment: double.tryParse(advance.text) ?? 0,
              );
              initial == null
                  ? await store.addOrder(order)
                  : await store.updateOrder(order);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}
