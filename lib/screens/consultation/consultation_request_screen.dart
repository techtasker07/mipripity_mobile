import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_bottom_nav.dart';

class ConsultationRequestScreen extends StatefulWidget {
  const ConsultationRequestScreen({super.key});

  @override
  State<ConsultationRequestScreen> createState() =>
      _ConsultationRequestScreenState();
}

class _ConsultationRequestScreenState extends State<ConsultationRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _topicCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  String _type = 'Property Valuation';
  bool _saving = false;

  @override
  void dispose() {
    _topicCtrl.dispose();
    _descriptionCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Request Consultation')),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _hero(),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(
                labelText: 'Consultation type',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: const [
                'Property Valuation',
                'Legal Advisory',
                'Investment Planning',
                'Property Management',
                'Market Analysis',
              ]
                  .map((item) =>
                      DropdownMenuItem(value: item, child: Text(item)))
                  .toList(),
              onChanged: (value) =>
                  setState(() => _type = value ?? 'Property Valuation'),
            ),
            const SizedBox(height: 12),
            _field(_topicCtrl, 'Topic', Icons.title_outlined),
            const SizedBox(height: 12),
            TextFormField(
              controller: _dateCtrl,
              readOnly: true,
              validator: (value) =>
                  value == null || value.isEmpty ? 'Required' : null,
              decoration: const InputDecoration(
                labelText: 'Preferred date',
                prefixIcon: Icon(Icons.event_outlined),
              ),
              onTap: _pickDate,
            ),
            const SizedBox(height: 12),
            _field(_descriptionCtrl, 'Describe what you need',
                Icons.description_outlined,
                maxLines: 5),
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
                  : const Icon(Icons.send_rounded),
              label: const Text('Submit Request'),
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
        'Request help from a property professional. We will match the request with an available consultant.',
        style: TextStyle(color: Colors.white, height: 1.4),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Required' : null,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (selected != null) {
      _dateCtrl.text = selected.toIso8601String().split('T').first;
    }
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
      await Supabase.instance.client.from('consultation_requests').insert({
        'user_id': user.id,
        'consultation_type': _type,
        'topic': _topicCtrl.text.trim(),
        'description': _descriptionCtrl.text.trim(),
        'preferred_date': _dateCtrl.text,
        'status': 'pending',
      });
      if (!mounted) return;
      Navigator.pop(context);
      _snack('Consultation request submitted.');
    } catch (e) {
      _snack('Could not submit request. Ensure consultation_requests exists.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
