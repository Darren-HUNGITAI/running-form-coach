import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';

class RetryErrorBanner extends StatelessWidget {
  const RetryErrorBanner({
    super.key,
    required this.tokens,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final AppColorTokens tokens;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.borderC),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: tokens.textMuted3),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}
