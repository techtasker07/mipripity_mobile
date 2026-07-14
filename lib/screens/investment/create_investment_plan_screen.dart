import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../utils/app_feedback.dart';

class CreateInvestmentPlanScreen extends StatefulWidget {
  final String vendorName;
  final String cacNumber;
  final String vendorContact;

  const CreateInvestmentPlanScreen({
    super.key,
    required this.vendorName,
    required this.cacNumber,
    required this.vendorContact,
  });

  @override
  State<CreateInvestmentPlanScreen> createState() =>
      _CreateInvestmentPlanScreenState();
}

class _CreateInvestmentPlanScreenState
    extends State<CreateInvestmentPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _unitPriceCtrl = TextEditingController();
  final _minUnitsCtrl = TextEditingController(text: '1');
  final _rateCtrl = TextEditingController(text: '18');
  final _termMinCtrl = TextEditingController(text: '1');
  final _termMaxCtrl = TextEditingController(text: '3');
  final _imageCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descriptionCtrl.dispose();
    _unitPriceCtrl.dispose();
    _minUnitsCtrl.dispose();
    _rateCtrl.dispose();
    _termMinCtrl.dispose();
    _termMaxCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Add Investment Plan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${widget.vendorName}\nCAC: ${widget.cacNumber}\nVendor verification confirmed',
                style: const TextStyle(color: Colors.white, height: 1.5),
              ),
            ),
            const SizedBox(height: 14),
            _field(_nameCtrl, 'Investment Plan name', Icons.business_center_outlined),
            const SizedBox(height: 12),
            _field(_descriptionCtrl, 'Investment Plan description', Icons.notes_outlined,
                maxLines: 4),
            const SizedBox(height: 12),
            _field(_unitPriceCtrl, 'Unit price (NGN)', Icons.payments_outlined,
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _field(
                      _minUnitsCtrl, 'Min units', Icons.grid_view_outlined,
                      keyboardType: TextInputType.number),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                      _rateCtrl, 'Annual return %', Icons.trending_up_rounded,
                      keyboardType: TextInputType.number),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _field(
                      _termMinCtrl, 'Min term', Icons.calendar_today_outlined,
                      keyboardType: TextInputType.number),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                      _termMaxCtrl, 'Max term', Icons.event_available_outlined,
                      keyboardType: TextInputType.number),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _field(_imageCtrl, 'Image URL (optional)', Icons.image_outlined,
                required: false),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.add_chart_rounded),
              label: Text(_saving ? 'Publishing...' : 'Publish Plan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    bool required = true,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: required
          ? (value) => value == null || value.trim().isEmpty ? 'Required' : null
          : null,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      AppFeedback.show(context, 'Please sign in to publish a plan.',
          type: AppFeedbackType.error);
      return;
    }
    setState(() => _saving = true);
    try {
      final image = _imageCtrl.text.trim();
      final payload = {
        'name': _nameCtrl.text.trim(),
        'description': _descriptionCtrl.text.trim(),
        'vendor_id': user.id,
        'vendor_name': widget.vendorName,
        'min_unit_price':
            double.tryParse(_unitPriceCtrl.text.replaceAll(',', '')) ?? 0,
        'min_units': int.tryParse(_minUnitsCtrl.text) ?? 1,
        'vendor_rate_margin': (double.tryParse(_rateCtrl.text) ?? 0) / 100,
        'term_years_min': int.tryParse(_termMinCtrl.text) ?? 1,
        'term_years_max': int.tryParse(_termMaxCtrl.text) ?? 1,
        'images': image.isEmpty ? <String>[] : [image],
        'is_active': true,
        'vendor_verification': {
          'mode': 'cac_review',
          'cac_number': widget.cacNumber,
          'contact': widget.vendorContact,
          'verified_at': DateTime.now().toIso8601String(),
        },
      };
      await _insertCompatiblePlan(payload);
      if (!mounted) return;
      AppFeedback.show(context, 'Investment plan published.',
          type: AppFeedbackType.success);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      AppFeedback.show(context, 'Could not publish plan: $e',
          type: AppFeedbackType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _insertCompatiblePlan(Map<String, dynamic> payload) async {
    final compatible = Map<String, dynamic>.from(payload);
    while (compatible.isNotEmpty) {
      try {
        await Supabase.instance.client
            .from('investment_plans')
            .insert(compatible);
        return;
      } catch (error) {
        final column = RegExp("'([^']+)' column").firstMatch(error.toString());
        final unavailable = column?.group(1);
        if (unavailable == null || !compatible.containsKey(unavailable)) {
          rethrow;
        }
        compatible.remove(unavailable);
      }
    }
  }
}
