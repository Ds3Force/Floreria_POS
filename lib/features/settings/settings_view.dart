import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key, required this.store});
  final PosStore store;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final businessName = TextEditingController();
  final businessPhone = TextEditingController();
  final businessAddress = TextEditingController();
  final ticketFooter = TextEditingController();
  final cashierName = TextEditingController();
  final cashierRole = TextEditingController(text: 'Cajero');
  bool loaded = false;
  String? activeCashierId;
  bool darkMode = false;

  @override
  void dispose() {
    businessName.dispose();
    businessPhone.dispose();
    businessAddress.dispose();
    ticketFooter.dispose();
    cashierName.dispose();
    cashierRole.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, String>>(
      future: widget.store.businessSettings(),
      builder: (context, snapshot) {
        final settings = snapshot.data ?? const <String, String>{};
        if (!loaded && settings.isNotEmpty) {
          businessName.text = settings['business_name'] ?? '';
          businessPhone.text = settings['business_phone'] ?? '';
          businessAddress.text = settings['business_address'] ?? '';
          ticketFooter.text = settings['ticket_footer'] ?? '';
          activeCashierId = settings['active_cashier_id'];
          darkMode = settings['theme_mode'] == 'dark';
          loaded = true;
        }

        return buildPageScaffold(
          'Configuración',
          'Negocio, ticket, apariencia, respaldo y cajeros',
          Column(
            children: [
              if (widget.store.activeCashier != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      label: Text(
                        'Sesión activa: ${widget.store.activeCashier!.name} • ${widget.store.activeCashier!.role}',
                      ),
                    ),
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Modo noche'),
                        subtitle: const Text(
                          'Cambia la apariencia general de la app',
                        ),
                        value: darkMode,
                        onChanged: (value) async {
                          setState(() => darkMode = value);
                          await widget.store.setDarkMode(value);
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: businessName,
                        decoration: buildInput('Nombre del negocio'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: businessPhone,
                        decoration: buildInput('Teléfono'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: businessAddress,
                        decoration: buildInput('Dirección'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: ticketFooter,
                        decoration: buildInput('Mensaje final del ticket'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final path = await widget.store
                                    .backupDatabaseAs();
                                if (context.mounted && path != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Respaldo guardado en: $path',
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.backup_outlined),
                              label: const Text('Respaldar base de datos'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final path = await widget.store
                                    .restoreDatabaseFromBackup();
                                if (context.mounted && path != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Respaldo restaurado. Cierra y vuelve a abrir la app para cargarlo.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.restore_outlined),
                              label: const Text('Restaurar respaldo'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: widget.store.canManageCatalog
                              ? () async {
                                  await widget.store.saveBusinessSettings(
                                    name: businessName.text.trim(),
                                    phone: businessPhone.text.trim(),
                                    address: businessAddress.text.trim(),
                                    ticketFooter: ticketFooter.text.trim(),
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Configuración guardada.',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              : null,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Guardar cambios'),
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
                      const Text(
                        'Cajero activo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            activeCashierId ?? widget.store.activeCashier?.id,
                        items: widget.store.cashiers
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text('${c.name} • ${c.role}'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) async {
                          if (value == null) return;
                          setState(() => activeCashierId = value);
                          await widget.store.setActiveCashier(value);
                        },
                        decoration: buildInput('Seleccionar cajero'),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      const Text(
                        'Agregar cajero',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: cashierName,
                        decoration: buildInput('Nombre del cajero'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: cashierRole,
                        decoration: buildInput('Rol'),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: widget.store.canManageCashiers
                              ? () async {
                                  if (cashierName.text.trim().isEmpty) return;
                                  await widget.store.addCashier(
                                    Cashier(
                                      id: 'cashier-${DateTime.now().millisecondsSinceEpoch}',
                                      name: cashierName.text.trim(),
                                      role: cashierRole.text.trim().isEmpty
                                          ? 'Cajero'
                                          : cashierRole.text.trim(),
                                    ),
                                  );
                                  cashierName.clear();
                                  cashierRole.text = 'Cajero';
                                  setState(() {});
                                }
                              : null,
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Agregar cajero'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...widget.store.cashiers.map(
                        (c) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(c.name),
                          subtitle: Text(c.role),
                          trailing: c.id == widget.store.activeCashier?.id
                              ? const Chip(label: Text('Activo'))
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
