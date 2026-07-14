import 'dart:math';

import 'package:flutter/material.dart';

import '../config/theme.dart';

class SecureCheckoutResult {
  final bool success;
  final String reference;

  const SecureCheckoutResult({
    required this.success,
    required this.reference,
  });
}

class SecureCheckoutService {
  static Future<SecureCheckoutResult?> start({
    required BuildContext context,
    required double amount,
    required String email,
    required String purpose,
  }) async {
    final reference =
        'MP_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9000) + 1000}';
    return showModalBottomSheet<SecureCheckoutResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SecureCheckoutSheet(
        amount: amount,
        email: email,
        purpose: purpose,
        reference: reference,
      ),
    );
  }
}

class _SecureCheckoutSheet extends StatefulWidget {
  final double amount;
  final String email;
  final String purpose;
  final String reference;

  const _SecureCheckoutSheet({
    required this.amount,
    required this.email,
    required this.purpose,
    required this.reference,
  });

  @override
  State<_SecureCheckoutSheet> createState() => _SecureCheckoutSheetState();
}

class _SecureCheckoutSheetState extends State<_SecureCheckoutSheet> {
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(Icons.lock_rounded, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mipripity Secure Checkout',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Protected payment authorization',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.purpose,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text(
                    'NGN ${widget.amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.email,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _row('Reference', widget.reference),
            _row('Status', _processing ? 'Processing' : 'Ready'),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _processing ? null : _complete,
                icon: _processing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.verified_user_rounded),
                label:
                    Text(_processing ? 'Authorising...' : 'Authorize Payment'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD81B8A),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11)),
            const Spacer(),
            Text(value,
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Future<void> _complete() async {
    setState(() => _processing = true);
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    Navigator.pop(
      context,
      SecureCheckoutResult(success: true, reference: widget.reference),
    );
  }
}
