import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';
import 'validators.dart';

Future<void> showCustomerDialog(
  BuildContext context,
  PosStore store, {
  Customer? initial,
}) async {
  final name = TextEditingController(text: initial?.name ?? '');
  final phone = TextEditingController(text: initial?.phone ?? '');
  final city = TextEditingController(text: initial?.city ?? '');
  String? error;

  await showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: Text(initial == null ? 'Nuevo cliente' : 'Editar cliente'),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: buildInput('Nombre')),
              const SizedBox(height: 12),
              TextField(controller: phone, decoration: buildInput('Teléfono')),
              const SizedBox(height: 12),
              TextField(controller: city, decoration: buildInput('Ciudad')),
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
                  () => error = 'Ponle un nombre válido al cliente.',
                );
              }
              if (!validateText(phone.text, min: 8)) {
                return setLocal(
                  () => error = 'El teléfono se ve demasiado corto.',
                );
              }
              if (!validateText(city.text, min: 2)) {
                return setLocal(
                  () => error = 'La ciudad necesita al menos 2 caracteres.',
                );
              }
              final customer = Customer(
                id:
                    initial?.id ??
                    'CLI-${DateTime.now().millisecondsSinceEpoch}',
                name: name.text.trim(),
                phone: phone.text.trim(),
                city: city.text.trim(),
              );
              initial == null
                  ? await store.addCustomer(customer)
                  : await store.updateCustomer(customer);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}
