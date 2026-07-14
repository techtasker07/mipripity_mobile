import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/marketplace_listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/co_living_provider.dart';
import '../../widgets/app_bottom_nav.dart';
import 'co_living_forum_screen.dart';

class CoLivingRequestScreen extends StatefulWidget {
  final MarketplaceListing listing;

  const CoLivingRequestScreen({super.key, required this.listing});

  @override
  State<CoLivingRequestScreen> createState() => _CoLivingRequestScreenState();
}

class _CoLivingRequestScreenState extends State<CoLivingRequestScreen> {
  static const _brandPink = Color(0xFFD81B8A);
  static final _amountFormat = NumberFormat.decimalPattern();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _occupationController = TextEditingController();
  final _ageController = TextEditingController();
  final _genderController = TextEditingController();
  final _religionController = TextEditingController();
  final _ethnicityController = TextEditingController();
  final _workScheduleController = TextEditingController();
  final _personalityController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  final _livingController = TextEditingController();
  final _pairController = TextEditingController();
  final _contributionController = TextEditingController();
  String _pairingStatus = 'searching';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user =
          Provider.of<AuthProvider>(context, listen: false).currentUser;
      _nameController.text = user?.displayName ?? '';
      _phoneController.text = user?.phoneNumber ?? '';
      _emailController.text = user?.email ?? '';
      Provider.of<CoLivingProvider>(context, listen: false)
          .fetchForum(widget.listing.id);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _occupationController.dispose();
    _ageController.dispose();
    _genderController.dispose();
    _religionController.dispose();
    _ethnicityController.dispose();
    _workScheduleController.dispose();
    _personalityController.dispose();
    _emergencyContactController.dispose();
    _livingController.dispose();
    _pairController.dispose();
    _contributionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CoLivingProvider>(context);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Join Co-Living'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            _listingPanel(),
            const SizedBox(height: 14),
            _connectedOccupantsPanel(provider),
            const SizedBox(height: 14),
            _statusSelector(),
            const SizedBox(height: 14),
            _section(
              title: 'Occupant Details',
              icon: Icons.badge_outlined,
              children: [
                _input(
                  controller: _nameController,
                  label: 'Full name',
                  validator: _required,
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _phoneController,
                  label: 'Phone number',
                  keyboardType: TextInputType.phone,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _emailController,
                  label: 'Email address',
                  keyboardType: TextInputType.emailAddress,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _input(
                        controller: _ageController,
                        label: 'Age',
                        keyboardType: TextInputType.number,
                        validator: _required,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _input(
                        controller: _genderController,
                        label: 'Gender',
                        validator: _required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _occupationController,
                  label: 'Occupation / Work type',
                  validator: _required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _input(
                        controller: _religionController,
                        label: 'Religion',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _input(
                        controller: _ethnicityController,
                        label: 'Ethnicity',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _workScheduleController,
                  label: 'Work / daily schedule',
                  hint: '9-5, hybrid, night shift, student schedule...',
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _personalityController,
                  label: 'Lifestyle and personality summary',
                  hint: 'Quiet, social, tidy, visitors, cooking habits...',
                  minLines: 3,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _livingController,
                  label: 'Living Profile',
                  hint:
                      'Quiet hours, cleanliness, pets, visitors, faith, work schedule...',
                  minLines: 4,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _emergencyContactController,
                  label: 'Emergency contact / reference',
                  hint: 'Name and phone number',
                ),
              ],
            ),
            const SizedBox(height: 14),
            _section(
              title: 'Pairing and Savings',
              icon: Icons.savings_outlined,
              children: [
                _input(
                  controller: _pairController,
                  label: _pairingStatus == 'searching'
                      ? 'Preferred pair'
                      : 'Connected occupant details',
                  hint:
                      'Gender preference, occupation, budget alignment, personality fit...',
                  minLines: 3,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                _input(
                  controller: _contributionController,
                  label: 'Target contribution (NGN)',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (_required(value) != null) return _required(value);
                    final parsed = double.tryParse(value!.replaceAll(',', ''));
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
              ],
            ),
            if (provider.error != null) ...[
              const SizedBox(height: 12),
              _errorBox(provider.error!),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: provider.isLoading ? null : _submit,
              icon: provider.isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.group_add_rounded),
              label: const Text('Create Request + Open Forum'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listingPanel() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, _brandPink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: widget.listing.primaryImage.isEmpty
                ? Container(
                    width: 86,
                    height: 86,
                    color: Colors.white24,
                    child: const Icon(Icons.apartment_rounded,
                        color: Colors.white),
                  )
                : Image.network(
                    widget.listing.primaryImage,
                    width: 86,
                    height: 86,
                    fit: BoxFit.cover,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selected apartment',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.listing.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_formatRent(widget.listing)}  |  ${widget.listing.location}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          _statusTile('searching', 'Searching', Icons.manage_search_rounded),
          _statusTile(
              'already_connected', 'Connected', Icons.diversity_3_rounded),
        ],
      ),
    );
  }

  Widget _connectedOccupantsPanel(CoLivingProvider provider) {
    final occupants = provider.requests;
    return _section(
      title: 'Already Applied Occupants',
      icon: Icons.people_alt_outlined,
      children: occupants.isEmpty
          ? [
              const Text(
                'No occupant has applied yet. Your interest can start the forum.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              )
            ]
          : occupants
              .take(4)
              .map(
                (request) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.person_rounded,
                          color: _brandPink, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${request['full_name'] ?? 'Occupant'} • ${request['pairing_status'] ?? 'active'}',
                          style: const TextStyle(
                              color: AppTheme.textPrimary, fontSize: 12),
                        ),
                      ),
                      Text(
                        'NGN ${_amountFormat.format((_number(request['target_contribution'])).round())}',
                        style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _statusTile(String value, String label, IconData icon) {
    final selected = _pairingStatus == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _pairingStatus = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 17,
                  color: selected ? Colors.white : AppTheme.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _brandPink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.primaryColor, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    String? hint,
    int minLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      minLines: minLines,
      maxLines: minLines == 1 ? 1 : 6,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppTheme.errorColor, fontSize: 12),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = Provider.of<CoLivingProvider>(context, listen: false);
    final ok = await provider.createRequest(
      listingId: widget.listing.id,
      listingTitle: widget.listing.title,
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      livingCondition: _livingController.text.trim(),
      preferredPair: _pairController.text.trim(),
      pairingStatus: _pairingStatus,
      targetContribution:
          double.parse(_contributionController.text.replaceAll(',', '')),
      details: {
        'email': _emailController.text.trim(),
        'age': _ageController.text.trim(),
        'gender': _genderController.text.trim(),
        'occupation': _occupationController.text.trim(),
        'religion': _religionController.text.trim(),
        'ethnicity': _ethnicityController.text.trim(),
        'work_schedule': _workScheduleController.text.trim(),
        'personality': _personalityController.text.trim(),
        'emergency_contact': _emergencyContactController.text.trim(),
        'lister_interest_match': {
          'class': widget.listing.targetClientClass,
          'category': widget.listing.targetClientCategory,
          'age_range': widget.listing.targetClientAgeRange,
          'religion': widget.listing.targetClientReligion,
          'ethnicity': widget.listing.targetClientEthnicity,
        },
      },
    );

    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CoLivingForumScreen(listing: widget.listing),
        ),
      );
    } else {
      final message = provider.error ?? 'Unable to create co-living request.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String _formatRent(MarketplaceListing listing) {
    final rawRent = listing.rawData['monthly_rent_amount'];
    final amount = rawRent is num
        ? rawRent.toDouble()
        : double.tryParse(rawRent?.toString() ?? '') ?? listing.price;
    return 'NGN ${_amountFormat.format(amount.round())}/mo';
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
