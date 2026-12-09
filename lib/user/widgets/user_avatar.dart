import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../config/api_config.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.url, this.bytes, this.size = 40});
  final String? url;
  final Uint8List? bytes;
  final double size;
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.person,
      color: Colors.grey.shade600,
      size: size * .65,
    );
    final path = url?.trim() ?? '';
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: Colors.grey.shade300,
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: bytes != null
              ? Image.memory(
                  bytes!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                )
              : path.isEmpty
              ? fallback
              : Image.network(
                  Uri.parse(ApiConfig.baseUrl).resolve(path).toString(),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}
