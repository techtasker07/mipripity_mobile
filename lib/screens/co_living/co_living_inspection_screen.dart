import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../models/marketplace_listing.dart';
import '../../widgets/app_bottom_nav.dart';

class CoLivingInspectionScreen extends StatefulWidget {
  final MarketplaceListing listing;

  const CoLivingInspectionScreen({super.key, required this.listing});

  @override
  State<CoLivingInspectionScreen> createState() =>
      _CoLivingInspectionScreenState();
}

class _CoLivingInspectionScreenState extends State<CoLivingInspectionScreen> {
  static const _brandPink = Color(0xFFD81B8A);
  static final _amountFormat = NumberFormat.decimalPattern();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _dateCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fee = widget.listing.inspectionFee;
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Request Inspection')),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.listing.title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(widget.listing.location,
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12)),
                const SizedBox(height: 12),
                _info(
                  Icons.payments_outlined,
                  fee == null
                      ? 'Inspection fee not disclosed'
                      : 'Inspection fee: ${widget.listing.currency} ${_amountFormat.format(fee.round())}',
                ),
                _info(
                  Icons.schedule_outlined,
                  'Inspection period: ${widget.listing.inspectionPeriod ?? 'Not specified'}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _field(_nameCtrl, 'Full name', Icons.person_outline),
          const SizedBox(height: 10),
          _field(_phoneCtrl, 'Phone number', Icons.phone_outlined,
              keyboardType: TextInputType.phone),
          const SizedBox(height: 10),
          _field(_dateCtrl, 'Preferred inspection date/time',
              Icons.event_available_outlined),
          const SizedBox(height: 10),
          _field(_noteCtrl, 'Inspection note', Icons.notes_outlined,
              maxLines: 4),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _loading ? null : _submit,
            icon: const Icon(Icons.send_outlined),
            label: const Text('Submit Inspection Request'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _brandPink,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          children: [
            Icon(icon, color: _brandPink, size: 16),
            const SizedBox(width: 7),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: AppTheme.textPrimary, fontSize: 12)),
            ),
          ],
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _brandPink),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Please sign in first.');
      await Supabase.instance.client
          .from('co_living_inspection_requests')
          .insert({
        'listing_id': widget.listing.id,
        'user_id': user.id,
        'full_name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'preferred_period': _dateCtrl.text.trim(),
        'note': _noteCtrl.text.trim(),
        'inspection_fee': widget.listing.inspectionFee,
        'status': 'pending',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inspection request submitted.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to submit inspection request: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
