import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'secure_checkout_service.dart';

class PaystackService {
  static const String publicKey =
      String.fromEnvironment('PAYSTACK_PUBLIC_KEY');
  static const String secretKey =
      String.fromEnvironment('PAYSTACK_SECRET_KEY');
  static const String baseUrl = 'https://api.paystack.co';

  final SupabaseClient _supabase = Supabase.instance.client;

  /// Initialize a payment transaction
  Future<Map<String, dynamic>?> initializeTransaction({
    required double amount,
    required String email,
    required String reference,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      debugPrint('Initializing transaction...');
      debugPrint('Amount: $amount');
      debugPrint('Email: $email');
      debugPrint('Reference: $reference');

      final response = await http.post(
        Uri.parse('$baseUrl/transaction/initialize'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'amount': (amount * 100).toInt(), // Convert to kobo
          'reference': reference,
          'metadata': metadata,
          'callback_url':
              'https://chotdmrutqiznkiwaaiy.supabase.co/functions/v1/paystack-callback',
        }),
      );

      debugPrint('Response status: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true) {
          return data['data'];
        } else {
          debugPrint('API returned false status: ${data['message']}');
          return null;
        }
      }
      debugPrint('Initialize transaction error: ${response.body}');
      return null;
    } catch (e) {
      debugPrint('Error initializing transaction: $e');
      return null;
    }
  }

  /// Verify transaction
  Future<bool> verifyTransaction(String reference) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/transaction/verify/$reference'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data']['status'] == 'success';
      }
      return false;
    } catch (e) {
      debugPrint('Error verifying transaction: $e');
      return false;
    }
  }

  /// Record deposit in database
  Future<bool> recordDeposit({
    required String listingId,
    required String userId,
    required double amount,
    required int percentage,
    required String reference,
    required String status,
  }) async {
    try {
      await _supabase.from('marketplace_deposits').insert({
        'listing_id': listingId,
        'user_id': userId,
        'amount': amount,
        'percentage': percentage,
        'payment_reference': reference,
        'payment_status': status,
        'payment_method': 'paystack',
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint('Error recording deposit: $e');
      return false;
    }
  }

  /// Generate unique reference
  String generateReference() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'DEP_$timestamp';
  }

  /// Open payment page
  Future<bool?> openPaymentPage(
      BuildContext context, String authorizationUrl) async {
    // Open in browser for all platforms
    final uri = Uri.parse(authorizationUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);

      // Show dialog to confirm payment
      if (!context.mounted) return false;

      return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Payment Confirmation'),
          content: const Text(
            'Have you completed the payment in your browser?\n\n'
            'Click "Yes" if payment was successful, or "No" to cancel.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No, Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              child: const Text('Yes, Completed'),
            ),
          ],
        ),
      );
    }
    return false;
  }

  /// Make deposit payment
  Future<Map<String, dynamic>> makeDeposit({
    required BuildContext context,
    required String listingId,
    required double amount,
    required int percentage,
    required String email,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final checkoutResult = await SecureCheckoutService.start(
        context: context,
        amount: amount,
        email: email,
        purpose: 'Marketplace property deposit',
      );
      if (checkoutResult?.success != true) {
        return {
          'success': false,
          'message': 'Payment was not completed. Please try again.'
        };
      }
      final recorded = await recordDeposit(
        listingId: listingId,
        userId: userId,
        amount: amount,
        percentage: percentage,
        reference: checkoutResult!.reference,
        status: 'completed',
      );
      if (recorded) {
        await _recordBidSystemMessage(
          listingId: listingId,
          userId: userId,
          email: email,
          amount: amount,
          percentage: percentage,
        );
      }
      return {
        'success': recorded,
        'message': recorded
            ? 'Deposit successful. Payment has been confirmed.'
            : 'Payment approved, but the record could not be saved.',
        'reference': checkoutResult.reference,
        'amount': amount,
        'percentage': percentage,
        'status': 'completed',
      };
    } catch (e) {
      debugPrint('Error making deposit: $e');
      return {
        'success': false,
        'message': 'An error occurred: ${e.toString()}'
      };
    }
  }

  Future<void> _recordBidSystemMessage({
    required String listingId,
    required String userId,
    required String email,
    required double amount,
    required int percentage,
  }) async {
    try {
      await _supabase.from('marketplace_bid_messages').insert({
        'listing_id': listingId,
        'user_id': userId,
        'sender_name': email,
        'message':
            'A $percentage% deposit bid was recorded for NGN ${amount.toStringAsFixed(0)}.',
        'message_type': 'system',
      });
    } catch (e) {
      debugPrint('Bid forum system message skipped: $e');
    }
  }
}
