import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../widgets/ui_bits.dart';

class InventoryView extends StatelessWidget {
  const InventoryView({super.key, required this.store});
  final PosStore store;

  @override
  Widget build(BuildContext context) {
    return buildPageScaffold(
      'Inventario',
      'Control visual de existencias',
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: store.products
                .map(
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
                              Text(product.category),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 10,
                              value: (product.stock / (product.minStock * 3))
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
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
