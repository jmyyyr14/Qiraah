import 'package:flutter/material.dart';
import 'editorial_components.dart';

class EmptyWidget extends StatelessWidget {
  const EmptyWidget({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return EditorialStateView.empty(
      icon: Icons.inbox_outlined,
      title: 'Belum ada data',
      description: message,
    );
  }
}
