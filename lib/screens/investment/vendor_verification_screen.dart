import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'create_investment_plan_screen.dart';

class VendorVerificationScreen extends StatefulWidget {
  const VendorVerificationScreen({super.key});

  @override
  State<VendorVerificationScreen> createState() =>
      _VendorVerificationScreenState();
}

class _VendorVerificationScreenState extends State<VendorVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameCtrl = TextEditingController();
  final _cacCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  bool _checking = false;

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _cacCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Vendor Verification')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_outlined,
                      color: Color(0xFFD81B8A), size: 32),
                  SizedBox(height: 12),
                  Text(
                    'Verified real estate vendors only.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'For this presentation build, CAC verification is simulated in-app. The submitted plan still saves to Supabase.',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _field(_businessNameCtrl, 'Registered business / company name',
                Icons.business_outlined),
            const SizedBox(height: 12),
            _field(_cacCtrl, 'CAC registration number',
                Icons.assignment_turned_in_outlined),
            const SizedBox(height: 12),
            _field(_contactCtrl, 'Vendor contact email / phone',
                Icons.contact_mail_outlined),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _checking ? null : _verify,
              icon: _checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.domain_verification_outlined),
              label: Text(_checking ? 'Verifying CAC...' : 'Verify Vendor'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD81B8A),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Required' : null,
    );
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _checking = true);
    await Future.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    setState(() => _checking = false);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CreateInvestmentPlanScreen(
          vendorName: _businessNameCtrl.text.trim(),
          cacNumber: _cacCtrl.text.trim(),
          vendorContact: _contactCtrl.text.trim(),
        ),
      ),
    );
  }
}
