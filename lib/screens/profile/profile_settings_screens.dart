import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../consultation/consultation_screen.dart';

const _profilePink = Color(0xFFD81B8A);

class EditProfileScreen extends StatefulWidget {
  final dynamic user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _firstCtrl;
  late final TextEditingController _lastCtrl;
  late final TextEditingController _phoneCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _firstCtrl = TextEditingController(text: widget.user?.firstName ?? '');
    _lastCtrl = TextEditingController(text: widget.user?.lastName ?? '');
    _phoneCtrl = TextEditingController(text: widget.user?.phoneNumber ?? '');
  }

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsShell(
      title: 'Edit Profile',
      subtitle:
          'Keep your personal details accurate for marketplace, poll and registry activity.',
      icon: Icons.person_pin_outlined,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child:
                      _field(_firstCtrl, 'First name', Icons.person_outline)),
              const SizedBox(width: 10),
              Expanded(
                  child: _field(_lastCtrl, 'Last name', Icons.person_outline)),
            ],
          ),
          const SizedBox(height: 12),
          _field(_phoneCtrl, 'Phone number', Icons.phone_outlined,
              keyboardType: TextInputType.phone),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _profilePink,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon,
      {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
          labelText: label, prefixIcon: Icon(icon, color: _profilePink)),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      await Supabase.instance.client.from('profiles').update({
        'first_name': _firstCtrl.text.trim(),
        'last_name': _lastCtrl.text.trim(),
        'phone_number': _phoneCtrl.text.trim(),
      }).eq('id', userId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Profile updated.'), backgroundColor: _profilePink),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class ChangePasswordScreen extends StatefulWidget {
  final String? email;

  const ChangePasswordScreen({super.key, required this.email});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    return _SettingsShell(
      title: 'Change Password',
      subtitle:
          'We will send a secure password reset link to your verified account email.',
      icon: Icons.lock_reset_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoTile(
            icon: Icons.email_outlined,
            title: widget.email ?? 'No email address',
            subtitle: 'Password reset destination',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _sending ? null : _send,
              icon: const Icon(Icons.send_outlined),
              label: Text(_sending ? 'Sending...' : 'Send Reset Link'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _profilePink,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _send() async {
    final email = widget.email;
    if (email == null || email.isEmpty) return;
    setState(() => _sending = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not send link: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool marketplace = true;
  bool polls = true;
  bool coLiving = true;
  bool registry = true;

  @override
  Widget build(BuildContext context) {
    return _SettingsShell(
      title: 'Notifications',
      subtitle: 'Choose the activity signals that matter most to you.',
      icon: Icons.notifications_active_outlined,
      child: Column(
        children: [
          _switchTile(
              'Marketplace timers',
              'Urgent listing countdowns and buyer activity.',
              marketplace,
              (v) => setState(() => marketplace = v)),
          _switchTile(
              'Poll rewards',
              'Vote earning opportunities and property poll updates.',
              polls,
              (v) => setState(() => polls = v)),
          _switchTile(
              'Co-living forums',
              'New occupants, pair requests and savings updates.',
              coLiving,
              (v) => setState(() => coLiving = v)),
          _switchTile(
              'Assets Registry',
              'Valuation reminders and retain/sell signals.',
              registry,
              (v) => setState(() => registry = v)),
        ],
      ),
    );
  }

  Widget _switchTile(
      String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: SwitchListTile.adaptive(
        value: value,
        onChanged: onChanged,
        activeThumbColor: _profilePink,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(subtitle),
      ),
    );
  }
}

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SettingsShell(
      title: 'Help & Support',
      subtitle:
          'Get guidance for account, marketplace, valuation and property workflows.',
      icon: Icons.support_agent_outlined,
      child: Column(
        children: [
          const _InfoTile(
            icon: Icons.chat_bubble_outline,
            title: 'General support',
            subtitle:
                'For account and platform help, describe the issue clearly and include your listing or property reference where applicable.',
          ),
          const SizedBox(height: 10),
          const _InfoTile(
            icon: Icons.verified_outlined,
            title: 'Valuation support',
            subtitle:
                'For asset pricing concerns, request a professional valuer after reviewing the Smart estimate.',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ConsultationScreen()),
              ),
              icon: const Icon(Icons.support_agent_rounded),
              label: const Text('Open Consultation'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _profilePink,
                side: const BorderSide(color: _profilePink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LegalInfoScreen extends StatelessWidget {
  final String title;
  final String body;
  final IconData icon;

  const LegalInfoScreen({
    super.key,
    required this.title,
    required this.body,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return _SettingsShell(
      title: title,
      subtitle: 'Important platform guidance for safer usage.',
      icon: icon,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: body
            .trim()
            .split('\n\n')
            .map(
              (paragraph) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  paragraph,
                  style: TextStyle(
                    color: paragraph.startsWith(RegExp(r'\d+\.'))
                        ? AppTheme.textPrimary
                        : AppTheme.textSecondary,
                    fontSize:
                        paragraph.startsWith(RegExp(r'\d+\.')) ? 12.5 : 12,
                    fontWeight: paragraph.startsWith(RegExp(r'\d+\.'))
                        ? FontWeight.w500
                        : FontWeight.w400,
                    height: 1.55,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _SettingsShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  const _SettingsShell({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _profilePink.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _profilePink.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: _profilePink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(subtitle,
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.35)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 18),
              ],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: _profilePink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
