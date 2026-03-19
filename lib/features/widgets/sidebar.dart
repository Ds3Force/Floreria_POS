import 'package:flutter/material.dart';

class PosSidebar extends StatelessWidget {
  const PosSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.dashboard_rounded, 'Dashboard'),
      (Icons.local_florist_rounded, 'Productos'),
      (Icons.point_of_sale_rounded, 'Ventas'),
      (Icons.assignment_rounded, 'Pedidos'),
      (Icons.people_rounded, 'Clientes'),
      (Icons.inventory_2_rounded, 'Inventario'),
      (Icons.bar_chart_rounded, 'Reportes'),
    ];

    return Container(
      width: 260,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFBF8),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: Color(0xFFE8F0E8),
              child: Icon(Icons.local_florist, color: Color(0xFF4A6B50)),
            ),
            title: Text(
              'Florería POS',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('Más ordenada, menos caos'),
          ),
          const SizedBox(height: 20),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final selected = index == selectedIndex;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onSelect(index),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF6D9773)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.$1,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF53715A),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        item.$2,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : const Color(0xFF314235),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1E6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Ahora las ventas pueden ir asociadas a cliente y los filtros ya sirven de verdad.',
            ),
          ),
        ],
      ),
    );
  }
}
