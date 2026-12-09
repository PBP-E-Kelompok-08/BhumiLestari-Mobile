import 'package:flutter/material.dart';

import '../dashboard/dashboard_widgets.dart';
import '../produk/model/produk.dart';
import '../reviews/widgets/review_product_thumbnail.dart';
import 'order_service.dart';

class OrderProductRow extends StatelessWidget {
  const OrderProductRow({
    super.key,
    required this.item,
    required this.service,
    required this.seller,
    this.detailed = false,
  });
  final OrderLine item;
  final OrderService service;
  final bool seller, detailed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          label: 'Foto ${item.name}',
          image: true,
          child: item.productId == null
              ? const ReviewProductThumbnail()
              : FutureBuilder<Produk>(
                  future: service.product(item.productId!, seller: seller),
                  builder: (_, snapshot) => ReviewProductThumbnail(
                    imageUrl:
                        snapshot.connectionState == ConnectionState.done &&
                            !snapshot.hasError &&
                            snapshot.data?.id == item.productId
                        ? snapshot.data?.imageUrl
                        : null,
                    baseUrl: service.client.baseUrl,
                  ),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!detailed) Text('${item.name} (${item.quantity})'),
              if (detailed) ...[
                Text('${item.quantity} × ${dashboardMoney(item.price)}'),
                Text('Subtotal: ${dashboardMoney(item.total)}'),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
