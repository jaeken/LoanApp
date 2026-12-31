import 'dart:typed_data';

import 'package:flutter/material.dart';

class ConditionPhoto extends StatelessWidget {
  final Uint8List bytes;

  const ConditionPhoto(this.bytes, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Image.memory(
        bytes,
        width: double.infinity,
        height: 180,
        fit: BoxFit.contain,
        semanticLabel: 'Equipment condition before borrowing',
        errorBuilder: (context, error, stackTrace) {
          return const Text('Photo unavailable');
        },
      ),
    );
  }
}
