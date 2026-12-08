import 'package:flutter/material.dart';

class ShippingOption {
  const ShippingOption({
    required this.name,
    required this.estimate,
    required this.price,
    required this.icon,
  });

  final String name;
  final String estimate;
  final int price;
  final IconData icon;
}
