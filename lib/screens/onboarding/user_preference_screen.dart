import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import 'privacy_consent_screen.dart';

class UserPreferenceScreen extends StatefulWidget {
  const UserPreferenceScreen({super.key});

  @override
  State<UserPreferenceScreen> createState() => _UserPreferenceScreenState();
}

class _UserPreferenceScreenState extends State<UserPreferenceScreen> {
  int _currentStep = 0;
  String? _selectedDiscovery;
  final Set<String> _selectedPurposes = {};
  final Set<String> _selectedCoLivingOptions = {};
  final Set<String> _selectedInterests = {};
  bool _isSaving = false;

  final List<String> _discoveryOptions = [
    'Google Play or Google search',
    'Friends or Family',
    'Instagram or Facebook',
    'TikTok',
    'YouTube',
    'TV or Streaming',
    'Real Estate Agent',
    'Other',
  ];

  final List<String> _purposeOptions = [
    'Looking to buy property',
    'Looking to sell property',
    'Looking to rent an apartment',
    'Looking to lease a property',
    'Looking to book a serviced apartment',
    'Looking to book an Airbnb',
    'Looking to book a room',
    'Investment opportunities',
    'Property verification',
    'Just browsing',
  ];

  final List<_CoLivingOption> _coLivingOptions = const [
    _CoLivingOption(
      title: 'Private apartment only',
      description: 'I prefer a full apartment without shared living spaces.',
      icon: Icons.meeting_room_outlined,
    ),
    _CoLivingOption(
      title: 'Open to co-living',
      description: 'Shared amenities are fine if the home is comfortable.',
      icon: Icons.diversity_3_outlined,
    ),
    _CoLivingOption(
      title: 'Roommate matching',
      description: 'Help me find compatible housemates before I move in.',
      icon: Icons.groups_2_outlined,
    ),
    _CoLivingOption(
      title: 'Serviced shared spaces',
      description: 'I want cleaning, security, internet and flexible terms.',
      icon: Icons.auto_awesome_outlined,
    ),
  ];

  final List<String> _interestOptions = [
    'Residential properties',
    'Commercial properties',
    'Land & plots',
    'Crowdfunding projects',
    'All of the above',
  ];

  Future<void> _completePreferences() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('user_discovery', _selectedDiscovery ?? '');
      await prefs.setStringList('user_purposes', _selectedPurposes.toList());
      await prefs.setStringList(
          'user_coliving_options', _selectedCoLivingOptions.toList());
      await prefs.setStringList('user_interests', _selectedInterests.toList());
      await prefs.setBool('preferences_complete', true);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const PrivacyConsentScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving preferences: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _completePreferences();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
                onPressed: _previousStep,
              )
            : null,
        actions: [
          TextButton(
            onPressed: _completePreferences,
            child: const Text(
              'Skip',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned(
            top: 80,
            left: 15,
            child: _buildDoodle(Icons.home_work_outlined, 35, 0.08),
          ),
          Positioned(
            top: 150,
            right: 20,
            child: _buildDoodle(Icons.apartment_outlined, 30, 0.06),
          ),
          Positioned(
            bottom: 250,
            left: 30,
            child: _buildDoodle(Icons.business_outlined, 28, 0.07),
          ),
          Positioned(
            bottom: 180,
            right: 25,
            child: _buildDoodle(Icons.villa_outlined, 32, 0.09),
          ),
          Positioned(
            top: 300,
            left: 50,
            child: _buildDoodle(Icons.location_on_outlined, 25, 0.06),
          ),
          Positioned(
            bottom: 350,
            right: 40,
            child: _buildDoodle(Icons.key_outlined, 27, 0.08),
          ),

          // Main content
          Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: LinearProgressIndicator(
                  value: (_currentStep + 1) / _totalSteps,
                  backgroundColor: AppTheme.borderColor,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryColor),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _buildCurrentStep(),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: (_canProceed() && !_isSaving) ? _nextStep : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      disabledBackgroundColor: AppTheme.borderColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            _currentStep == _totalSteps - 1
                                ? 'Get Started'
                                : 'Continue',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDoodle(IconData icon, double size, double opacity) {
    return Transform.rotate(
      angle: 0.15,
      child: Icon(
        icon,
        size: size,
        color: AppTheme.primaryColor.withValues(alpha: opacity),
      ),
    );
  }

  bool _canProceed() {
    final coLivingStep = _shouldShowCoLivingStep && _currentStep == 2;
    final interestStep = _currentStep == (_shouldShowCoLivingStep ? 3 : 2);
    switch (_currentStep) {
      case 0:
        return _selectedDiscovery != null;
      case 1:
        return _selectedPurposes.isNotEmpty;
      case 2:
        if (coLivingStep) return _selectedCoLivingOptions.isNotEmpty;
        return interestStep && _selectedInterests.isNotEmpty;
      case 3:
        return _selectedInterests.isNotEmpty;
      default:
        return false;
    }
  }

  Widget _buildCurrentStep() {
    if (_currentStep == 0) return _buildDiscoveryStep();
    if (_currentStep == 1) return _buildPurposeStep();
    if (_shouldShowCoLivingStep && _currentStep == 2) {
      return _buildCoLivingStep();
    }
    return _buildInterestStep();
  }

  bool get _shouldShowCoLivingStep =>
      _selectedPurposes.contains('Looking to rent an apartment');

  int get _totalSteps => _shouldShowCoLivingStep ? 4 : 3;

  Widget _buildDiscoveryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How did you find out about us?',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 20),
        ..._discoveryOptions.map((option) => _buildOption(
              option,
              _selectedDiscovery == option,
              () => setState(() => _selectedDiscovery = option),
            )),
      ],
    );
  }

  Widget _buildPurposeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What brought you to Mipripity?',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Select all that apply',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        ..._purposeOptions.map((option) => _buildMultiSelectOption(
              option,
              _selectedPurposes.contains(option),
              () {
                setState(() {
                  if (_selectedPurposes.contains(option)) {
                    _selectedPurposes.remove(option);
                  } else {
                    _selectedPurposes.add(option);
                  }
                });
              },
            )),
      ],
    );
  }

  Widget _buildInterestStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What are you interested in?',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Select all that apply',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        ..._interestOptions.map((option) => _buildMultiSelectOption(
              option,
              _selectedInterests.contains(option),
              () {
                setState(() {
                  if (_selectedInterests.contains(option)) {
                    _selectedInterests.remove(option);
                  } else {
                    _selectedInterests.add(option);
                  }
                });
              },
            )),
      ],
    );
  }

  Widget _buildCoLivingStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryColor, Color(0xFFD81B8A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.20),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.home_work_rounded, color: Colors.white, size: 30),
              SizedBox(height: 14),
              Text(
                'Co-Living Preferences',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Tell us how flexible your apartment search should be.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ..._coLivingOptions.map((option) {
          final isSelected = _selectedCoLivingOptions.contains(option.title);
          return GestureDetector(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedCoLivingOptions.remove(option.title);
                } else {
                  _selectedCoLivingOptions.add(option.title);
                }
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFD81B8A)
                      : AppTheme.borderColor,
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isSelected ? const Color(0xFFD81B8A) : Colors.black)
                        .withValues(alpha: isSelected ? 0.12 : 0.04),
                    blurRadius: isSelected ? 18 : 10,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.12),
                          const Color(0xFFD81B8A).withValues(alpha: 0.14),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      option.icon,
                      color: isSelected
                          ? const Color(0xFFD81B8A)
                          : AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          option.title,
                          style: TextStyle(
                            color: isSelected
                                ? AppTheme.primaryColor
                                : AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          option.description,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    const Icon(Icons.check_circle,
                        color: Color(0xFFD81B8A), size: 22),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildOption(String text, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildMultiSelectOption(
      String text, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  color:
                      isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: AppTheme.primaryColor,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _CoLivingOption {
  final String title;
  final String description;
  final IconData icon;

  const _CoLivingOption({
    required this.title,
    required this.description,
    required this.icon,
  });
}
