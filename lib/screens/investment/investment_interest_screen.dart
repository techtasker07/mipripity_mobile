import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_feedback.dart';

class InvestmentInterestScreen extends StatefulWidget {
  const InvestmentInterestScreen({super.key});

  @override
  State<InvestmentInterestScreen> createState() =>
      _InvestmentInterestScreenState();
}

class _InvestmentInterestScreenState extends State<InvestmentInterestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _horizonCtrl = TextEditingController(text: '2');
  final _goalCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _riskProfile = 'Balanced';
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _horizonCtrl.dispose();
    _goalCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Add Investment Interest')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _hero(),
            const SizedBox(height: 16),
            _field(_amountCtrl, 'Target investment amount (NGN)',
                Icons.payments_outlined,
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            _field(_horizonCtrl, 'Preferred investment term (years)',
                Icons.timelapse_outlined,
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _riskProfile,
              decoration: const InputDecoration(
                labelText: 'Risk profile',
                prefixIcon: Icon(Icons.speed_outlined),
              ),
              items: const ['Conservative', 'Balanced', 'Growth']
                  .map((item) =>
                      DropdownMenuItem(value: item, child: Text(item)))
                  .toList(),
              onChanged: (value) =>
                  setState(() => _riskProfile = value ?? 'Balanced'),
            ),
            const SizedBox(height: 12),
            _field(_goalCtrl, 'Investment goal', Icons.flag_outlined),
            const SizedBox(height: 12),
            _field(_notesCtrl, 'Additional notes', Icons.notes_outlined,
                maxLines: 4, required: false),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.add_chart_rounded),
              label: const Text('Submit Interest'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, Color(0xFFD81B8A)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Text(
        'Tell us what you want to invest in. The team can match you with suitable plans and proposals.',
        style: TextStyle(color: Colors.white, height: 1.4),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    int maxLines = 1,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: required
          ? (value) => value == null || value.trim().isEmpty ? 'Required' : null
          : null,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    if (user == null) {
      _snack('Please sign in first.');
      return;
    }

    setState(() => _saving = true);
    try {
      await Supabase.instance.client.from('investment_interests').insert({
        'user_id': user.id,
        'target_amount':
            double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0,
        'term_years': int.tryParse(_horizonCtrl.text) ?? 0,
        'risk_profile': _riskProfile,
        'goal': _goalCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'status': 'pending',
      });
      if (!mounted) return;
      Navigator.pop(context);
      _snack('Investment interest submitted.');
    } catch (e) {
      _snack('Could not submit interest. Ensure investment_interests exists.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String message) {
    final isError = message.toLowerCase().contains('could not') ||
        message.contains('sign in');
    AppFeedback.show(
      context,
      message,
      type: isError ? AppFeedbackType.error : AppFeedbackType.success,
    );
  }
}
