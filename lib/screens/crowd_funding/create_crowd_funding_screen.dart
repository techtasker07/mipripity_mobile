import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/crowd_funding_provider.dart';
import '../../config/theme.dart';

const Color _brandPink = Color(0xFFD81B8A);

class CreateCrowdFundingScreen extends StatefulWidget {
  const CreateCrowdFundingScreen({super.key});

  @override
  State<CreateCrowdFundingScreen> createState() =>
      _CreateCrowdFundingScreenState();
}

class _CreateCrowdFundingScreenState extends State<CreateCrowdFundingScreen> {
  static const double _maxPropertyAmount = 9999999999.99;
  static const double _maxContributionAmount = 99999999.99;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _priceController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _minContributionController = TextEditingController(text: '1000');
  final _maxContributionController = TextEditingController();

  bool _loading = false;
  String _friendSearch = '';
  String _categoryId = '';
  DateTime? _deadline;
  final List<String> _selectedFeatures = [];
  final Set<String> _selectedFriendIds = {};

  final List<String> _availableFeatures = [
    'Swimming Pool',
    'Gym',
    'Parking',
    'Security',
    'Generator',
    'Water Treatment',
    'Elevator',
    'Balcony',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CrowdFundingProvider>(context, listen: false).fetchFriends();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _targetAmountController.dispose();
    _minContributionController.dispose();
    _maxContributionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final price = _parseAmount(_priceController.text)!;
    final targetAmount = _parseAmount(_targetAmountController.text)!;
    final minContribution = _parseAmount(_minContributionController.text)!;
    final maxContribution = _maxContributionController.text.trim().isNotEmpty
        ? _parseAmount(_maxContributionController.text)
        : null;

    final amountError = _validateFundingAmounts(
      price: price,
      targetAmount: targetAmount,
      minContribution: minContribution,
      maxContribution: maxContribution,
    );

    if (amountError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(amountError),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    final data = {
      'title': _titleController.text,
      'description': _descriptionController.text,
      'location': _locationController.text,
      'price': price,
      'target_amount': targetAmount,
      'min_contribution': minContribution,
      'max_contribution': maxContribution,
      'category_id': _categoryId.isNotEmpty
          ? _categoryId
          : '550e8400-e29b-41d4-a716-446655440001',
      'features': _selectedFeatures,
      'deadline': _deadline?.toIso8601String(),
    };

    final provider = Provider.of<CrowdFundingProvider>(context, listen: false);
    final success = await provider.createProperty(
      data,
      invitedFriendIds: _selectedFriendIds.toList(),
    );

    setState(() => _loading = false);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _selectedFriendIds.isEmpty
                ? 'Campaign created successfully!'
                : 'Campaign created and invitations sent!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else if (mounted) {
      final error = provider.error ?? 'Failed to create campaign';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_friendlyProviderError(error)),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  double? _parseAmount(String value) {
    final normalized = value.replaceAll(',', '').trim();
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  String? _validateRequiredAmount(String? value, {double? max}) {
    final amount = _parseAmount(value ?? '');
    if (amount == null) return 'Enter a valid amount';
    if (amount <= 0) return 'Amount must be greater than zero';
    if (max != null && amount > max) {
      return 'Maximum allowed is ${_formatPlainAmount(max)}';
    }
    return null;
  }

  String? _validateOptionalAmount(String? value, {double? max}) {
    if ((value ?? '').trim().isEmpty) return null;
    return _validateRequiredAmount(value, max: max);
  }

  String? _validateMaxContribution(String? value) {
    final basicError = _validateOptionalAmount(
      value,
      max: _maxContributionAmount,
    );
    if (basicError != null) return basicError;

    final maxContribution = _parseAmount(value ?? '');
    if (maxContribution == null) return null;

    final minContribution = _parseAmount(_minContributionController.text);
    if (minContribution != null && maxContribution < minContribution) {
      return 'Leave empty, or enter at least ${_formatPlainAmount(minContribution)}';
    }

    final targetAmount = _parseAmount(_targetAmountController.text);
    if (targetAmount != null && maxContribution > targetAmount) {
      return 'Cannot exceed target amount';
    }

    return null;
  }

  String? _validateFundingAmounts({
    required double price,
    required double targetAmount,
    required double minContribution,
    required double? maxContribution,
  }) {
    if (targetAmount > price) {
      return 'Target amount cannot exceed property value';
    }

    if (minContribution > targetAmount) {
      return 'Minimum contribution cannot exceed target amount';
    }

    if (maxContribution != null && maxContribution < minContribution) {
      return 'Maximum contribution must be empty or at least ${_formatPlainAmount(minContribution)}';
    }

    if (maxContribution != null && maxContribution > targetAmount) {
      return 'Maximum contribution cannot exceed target amount';
    }

    return null;
  }

  String _formatPlainAmount(double amount) {
    return 'NGN ${amount.toStringAsFixed(0)}';
  }

  String _friendlyProviderError(String error) {
    final lower = error.toLowerCase();
    if (lower.contains('numeric field overflow') ||
        lower.contains('out of range')) {
      return 'One of the amounts is too large for this campaign table.';
    }
    if (lower.contains('violates check constraint') ||
        lower.contains('check constraint')) {
      return 'Please check the campaign amount limits and status values.';
    }
    return error;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CrowdFundingProvider>(context);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Create Campaign'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSection(
              'Property Information',
              Icons.home_outlined,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Property Title *',
                    hintText: 'e.g., 3 Bedroom Apartment in Lekki',
                  ),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Location *',
                    hintText: 'e.g., Lekki Phase 1, Lagos',
                  ),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description *',
                    hintText: 'Describe the property...',
                  ),
                  maxLines: 4,
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(
                    labelText: 'Property Value (NGN) *',
                    hintText: '50000000',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      _validateRequiredAmount(v, max: _maxPropertyAmount),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _categoryId.isEmpty ? null : _categoryId,
                  decoration: const InputDecoration(
                    labelText: 'Property Type *',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: '550e8400-e29b-41d4-a716-446655440001',
                      child: Text('Residential'),
                    ),
                    DropdownMenuItem(
                      value: '550e8400-e29b-41d4-a716-446655440002',
                      child: Text('Commercial'),
                    ),
                    DropdownMenuItem(
                      value: '550e8400-e29b-41d4-a716-446655440003',
                      child: Text('Land'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v ?? ''),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Funding Configuration
            _buildSection(
              'Funding Configuration',
              Icons.monetization_on_outlined,
              children: [
                TextFormField(
                  controller: _targetAmountController,
                  decoration: const InputDecoration(
                    labelText: 'Target Amount (NGN) *',
                    hintText: '10000000',
                    helperText: 'Total amount this campaign needs to raise.',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      _validateRequiredAmount(v, max: _maxPropertyAmount),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _minContributionController,
                  decoration: const InputDecoration(
                    labelText: 'Min Contribution (NGN) *',
                    hintText: '1000',
                    helperText: 'Lowest amount one contributor can pay.',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      _validateRequiredAmount(v, max: _maxContributionAmount),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _maxContributionController,
                  decoration: const InputDecoration(
                    labelText: 'Max Contribution Per Person (NGN)',
                    hintText: 'Optional',
                    helperText:
                        'Leave empty for no cap. This is an amount, not contributor count.',
                    helperMaxLines: 2,
                  ),
                  keyboardType: TextInputType.number,
                  validator: _validateMaxContribution,
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Campaign Deadline'),
                  subtitle: Text(
                    _deadline != null
                        ? '${_deadline!.day}/${_deadline!.month}/${_deadline!.year}'
                        : 'Not set',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() => _deadline = date);
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Features
            _buildSection(
              'Property Features',
              Icons.check_circle_outline,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableFeatures.map((feature) {
                    final isSelected = _selectedFeatures.contains(feature);
                    return FilterChip(
                      label: Text(feature),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedFeatures.add(feature);
                          } else {
                            _selectedFeatures.remove(feature);
                          }
                        });
                      },
                      selectedColor:
                          AppTheme.primaryColor.withValues(alpha: 0.2),
                      checkmarkColor: AppTheme.primaryColor,
                    );
                  }).toList(),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _buildInviteFriendsSection(provider),

            const SizedBox(height: 32),

            // Submit Button
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text('Create Campaign'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, IconData icon,
      {required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppTheme.primaryColor, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInviteFriendsSection(CrowdFundingProvider provider) {
    final friends = provider.friends;
    final query = _friendSearch.trim().toLowerCase();
    final filteredFriends = query.isEmpty
        ? friends
        : friends.where((friend) {
            return [
              friend.displayName,
              friend.email,
              friend.phoneNumber,
            ].whereType<String>().join(' ').toLowerCase().contains(query);
          }).toList();

    return _buildSection(
      'Invite Friends',
      Icons.group_add_outlined,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryColor.withValues(alpha: 0.06),
                _brandPink.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.primaryColor.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.handshake_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Friends are people connected through app shares and registered contact matches. Selected friends will receive campaign invitations.',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (value) => setState(() => _friendSearch = value),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, size: 20),
                  labelText: 'Search friends',
                  hintText: 'Name, email, or phone',
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filledTonal(
              tooltip: 'Refresh friends',
              onPressed: () => provider.fetchFriends(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (friends.isEmpty)
          _buildNoFriendsState()
        else if (filteredFriends.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: Text(
                'No friends match your search',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ),
          )
        else
          Column(
            children: filteredFriends
                .map((friend) => _buildFriendTile(friend))
                .toList(),
          ),
        if (_selectedFriendIds.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _brandPink.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _brandPink.withValues(alpha: 0.18)),
            ),
            child: Text(
              '${_selectedFriendIds.length} friend${_selectedFriendIds.length == 1 ? '' : 's'} selected for invitation',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNoFriendsState() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.contacts_outlined,
            color: AppTheme.primaryColor,
            size: 34,
          ),
          const SizedBox(height: 10),
          const Text(
            'No friends available yet',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Share the app with people you know. When they register through your invite, they will appear here for campaign invitations.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Native contact sync requires the mobile contacts permission plugin. Friend invitations from shares are available now.',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.perm_contact_calendar_outlined, size: 18),
            label: const Text('Contact sync permission'),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendTile(CrowdFundingFriend friend) {
    final selected = _selectedFriendIds.contains(friend.id);
    final trimmedName = friend.displayName.trim();
    final initial = trimmedName.isNotEmpty
        ? trimmedName.substring(0, 1).toUpperCase()
        : 'U';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: selected
            ? AppTheme.primaryColor.withValues(alpha: 0.06)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? AppTheme.primaryColor.withValues(alpha: 0.32)
              : AppTheme.borderColor,
        ),
      ),
      child: CheckboxListTile(
        value: selected,
        onChanged: (value) {
          setState(() {
            if (value == true) {
              _selectedFriendIds.add(friend.id);
            } else {
              _selectedFriendIds.remove(friend.id);
            }
          });
        },
        activeColor: AppTheme.primaryColor,
        checkboxShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
        secondary: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryColor, _brandPink],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        title: Text(
          friend.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          friend.subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
        ),
      ),
    );
  }
}
