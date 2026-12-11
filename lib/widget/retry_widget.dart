import 'package:flutter/material.dart';
import 'editorial_components.dart';

class RetryWidget extends StatelessWidget {
  const RetryWidget({
    super.key,
    required this.message,
    required this.onRetryPressed,
  });

  final String message;
  final VoidCallback onRetryPressed;

  @override
  Widget build(BuildContext context) {
    return EditorialStateView.error(
      title: 'Gagal memuat data',
      description: message,
      onRetry: onRetryPressed,
    );
  }
}
