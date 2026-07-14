import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';

class CaptureProspectScreen extends StatefulWidget {
  const CaptureProspectScreen({super.key});

  @override
  State<CaptureProspectScreen> createState() => _CaptureProspectScreenState();
}

class _CaptureProspectScreenState extends State<CaptureProspectScreen> {
  final _addressCtrl = TextEditingController();
  final _sqmCtrl = TextEditingController();
  final _bedroomsCtrl = TextEditingController();
  final _bathroomsCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  final _currentUseCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  _FlowStep _step = _FlowStep.capture;
  File? _capturedImage;
  bool _saving = false;
  String? _error;
  String _propertyType = 'building';
  String _ownershipStatus = 'owned';
  String _timeline = '3-6 months';
  _ProspectGenerationResult? _result;
  _PropertyProspect? _selectedProspect;
  _ProspectSector _activeSector = _ProspectSector.valueMaximization;

  @override
  void dispose() {
    _addressCtrl.dispose();
    _sqmCtrl.dispose();
    _bedroomsCtrl.dispose();
    _bathroomsCtrl.dispose();
    _budgetCtrl.dispose();
    _currentUseCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 88,
      maxWidth: 1800,
    );
    if (picked == null) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _capturedImage = File(picked.path);
      _step = _FlowStep.form;
      _error = null;
    });
  }

  Future<void> _generateProspects() async {
    if (_addressCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Add the property address or location first.');
      return;
    }

    setState(() {
      _step = _FlowStep.generating;
      _saving = true;
      _error = null;
    });

    try {
      final imageUrl = await _uploadImageIfAvailable();
      final formData = _ProspectFormData(
        address: _addressCtrl.text.trim(),
        propertyType: _propertyType,
        squareMeters: double.tryParse(_sqmCtrl.text.trim()),
        bedrooms: int.tryParse(_bedroomsCtrl.text.trim()),
        bathrooms: double.tryParse(_bathroomsCtrl.text.trim()),
        currentUse: _currentUseCtrl.text.trim().isEmpty
            ? _defaultCurrentUse(_propertyType)
            : _currentUseCtrl.text.trim(),
        ownershipStatus: _ownershipStatus,
        budget: _budgetCtrl.text.trim().isEmpty
            ? 'Flexible'
            : _budgetCtrl.text.trim(),
        timeline: _timeline,
        additionalInfo: _notesCtrl.text.trim(),
        imageUrl: imageUrl,
      );

      final analysis = _VisionLikeAnalysis.fromForm(
        formData: formData,
        hasImage: _capturedImage != null,
      );

      await Future<void>.delayed(const Duration(milliseconds: 1100));

      final generated = _ProspectEngine().generate(
        formData: formData,
        analysis: analysis,
      );

      await _saveAnalysis(formData, analysis, generated);

      if (!mounted) return;
      setState(() {
        _result = generated;
        _selectedProspect = generated.sectors.valueMaximization.first;
        _activeSector = _ProspectSector.valueMaximization;
        _step = _FlowStep.results;
        _saving = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _step = _FlowStep.form;
        _saving = false;
      });
    }
  }

  Future<String?> _uploadImageIfAvailable() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Please sign in before generating prospects.');
    }
    if (_capturedImage == null) return null;

    final bytes = await _capturedImage!.readAsBytes();
    final fileName = 'prospect_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final path = 'prospects/$userId/$fileName';

    await Supabase.instance.client.storage.from('property-images').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    return Supabase.instance.client.storage
        .from('property-images')
        .getPublicUrl(path);
  }

  Future<void> _saveAnalysis(
    _ProspectFormData formData,
    _VisionLikeAnalysis analysis,
    _ProspectGenerationResult generated,
  ) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final analysisRow = await client
          .from('property_analyses')
          .insert({
            'user_id': userId,
            'property_address': formData.address,
            'property_type': formData.propertyType,
            'square_meters': formData.squareMeters,
            'bedrooms': formData.bedrooms,
            'bathrooms': formData.bathrooms,
            'current_use': formData.currentUse,
            'budget_range': formData.budget,
            'timeline': formData.timeline,
            'ownership_status': formData.ownershipStatus,
            'additional_info': formData.additionalInfo.isEmpty
                ? null
                : formData.additionalInfo,
            'property_image_url': formData.imageUrl,
            'vision_analysis': analysis.toJson(),
          })
          .select('id')
          .single();

      final analysisId = analysisRow['id'] as String;
      final prospectsToInsert = generated.prospects.map((prospect) {
        return {
          'analysis_id': analysisId,
          'title': prospect.title,
          'description': prospect.description,
          'category': prospect.category,
          'feasibility_score': prospect.feasibilityScore,
          'estimated_revenue_min': prospect.estimatedRevenueMin,
          'estimated_revenue_max': prospect.estimatedRevenueMax,
          'revenue_timeframe': prospect.revenueTimeframe,
          'estimated_cost_min': prospect.estimatedCostMin,
          'estimated_cost_max': prospect.estimatedCostMax,
          'cost_breakdown': prospect.costBreakdown,
          'planning_duration': prospect.planningDuration,
          'execution_duration': prospect.executionDuration,
          'total_duration': prospect.totalDuration,
          'requirements': prospect.requirements,
          'benefits': prospect.benefits,
          'risks': prospect.risks,
          'next_steps': prospect.nextSteps,
          'tags': prospect.tags,
          'market_demand': prospect.marketDemand,
          'complexity': prospect.complexity,
        };
      }).toList();

      await client.from('property_prospects').insert(prospectsToInsert);

      await client.from('property_analysis_insights').insert({
        'analysis_id': analysisId,
        'property_strengths': generated.insights.propertyStrengths,
        'market_opportunities': generated.insights.marketOpportunities,
        'considerations': generated.insights.considerations,
        'total_prospects': generated.summary.totalProspects,
        'average_feasibility': generated.summary.averageFeasibility,
        'potential_revenue_min': generated.summary.potentialRevenueMin,
        'potential_revenue_max': generated.summary.potentialRevenueMax,
      });
    } catch (e) {
      debugPrint('Prospect analysis generated but could not be saved: $e');
    }
  }

  void _resetFlow() {
    setState(() {
      _step = _FlowStep.capture;
      _capturedImage = null;
      _result = null;
      _selectedProspect = null;
      _activeSector = _ProspectSector.valueMaximization;
      _error = null;
      _addressCtrl.clear();
      _sqmCtrl.clear();
      _bedroomsCtrl.clear();
      _bathroomsCtrl.clear();
      _budgetCtrl.clear();
      _currentUseCtrl.clear();
      _notesCtrl.clear();
      _propertyType = 'building';
      _ownershipStatus = 'owned';
      _timeline = '3-6 months';
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: min(screenHeight * 0.92, 820.0),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F8FB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: switch (_step) {
        _FlowStep.capture => _CaptureStep(
            onCamera: () => _pickImage(ImageSource.camera),
            onGallery: () => _pickImage(ImageSource.gallery),
            onManual: () => setState(() => _step = _FlowStep.form),
            onClose: () => Navigator.pop(context),
          ),
        _FlowStep.form => _DetailsStep(
            image: _capturedImage,
            addressCtrl: _addressCtrl,
            sqmCtrl: _sqmCtrl,
            bedroomsCtrl: _bedroomsCtrl,
            bathroomsCtrl: _bathroomsCtrl,
            budgetCtrl: _budgetCtrl,
            currentUseCtrl: _currentUseCtrl,
            notesCtrl: _notesCtrl,
            propertyType: _propertyType,
            ownershipStatus: _ownershipStatus,
            timeline: _timeline,
            saving: _saving,
            error: _error,
            onPropertyTypeChanged: (value) =>
                setState(() => _propertyType = value),
            onOwnershipChanged: (value) =>
                setState(() => _ownershipStatus = value),
            onTimelineChanged: (value) => setState(() => _timeline = value),
            onBack: () => setState(() => _step = _FlowStep.capture),
            onSubmit: _generateProspects,
          ),
        _FlowStep.generating => _GeneratingStep(
            hasImage: _capturedImage != null,
            address: _addressCtrl.text.trim(),
          ),
        _FlowStep.results => _ResultsStep(
            result: _result!,
            selectedProspect: _selectedProspect,
            activeSector: _activeSector,
            image: _capturedImage,
            address: _addressCtrl.text.trim(),
            onClose: () => Navigator.pop(context),
            onNew: _resetFlow,
            onSectorChanged: (sector) {
              final list = sector == _ProspectSector.valueMaximization
                  ? _result!.sectors.valueMaximization
                  : _result!.sectors.alternativeUses;
              setState(() {
                _activeSector = sector;
                _selectedProspect = list.first;
              });
            },
            onProspectSelected: (prospect) =>
                setState(() => _selectedProspect = prospect),
          ),
      },
    );
  }
}

enum _FlowStep { capture, form, generating, results }

enum _ProspectSector { valueMaximization, alternativeUses }

String _defaultCurrentUse(String propertyType) {
  return switch (propertyType) {
    'land' => 'Vacant land',
    'space' => 'Open space',
    'apartment' => 'Residential occupancy',
    _ => 'Mixed property use',
  };
}

String _propertyTypeLabel(String value) {
  return switch (value) {
    'apartment' => 'Apartment',
    'space' => 'Space',
    'land' => 'Land',
    _ => 'Building',
  };
}

String _formatMoney(num value) {
  final formatter = NumberFormat.compactCurrency(
    locale: 'en_NG',
    symbol: 'NGN ',
    decimalDigits: 1,
  );
  return formatter.format(value);
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 42,
        height: 4,
        margin: const EdgeInsets.only(top: 10, bottom: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFD8DDE8),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}

class _CaptureStep extends StatelessWidget {
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onManual;
  final VoidCallback onClose;

  const _CaptureStep({
    required this.onCamera,
    required this.onGallery,
    required this.onManual,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final name = (metadata['first_name'] as String?) ??
        (metadata['given_name'] as String?) ??
        user?.email?.split('@').first ??
        'there';

    return Column(
      children: [
        const _SheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 12, 0),
          child: Row(
            children: [
              const _BrandMark(icon: Icons.auto_awesome_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Prospect Studio',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      'Hi $name, turn a property into a practical plan.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded,
                    color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.22),
                        blurRadius: 24,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.psychology_rounded,
                                    color: Colors.white, size: 15),
                                SizedBox(width: 6),
                                Text(
                                  'Smart prospect lens',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.bolt_rounded,
                              color: AppTheme.secondaryColor, size: 26),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Capture. Contextualize. Compare opportunities.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          height: 1.12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Generate value-maximization and alternative-use suggestions with feasibility, cost, revenue, and next actions.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 22),
                      _CaptureLens(onTap: onCamera),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.camera_alt_outlined,
                        title: 'Camera',
                        subtitle: 'Scan property',
                        color: AppTheme.primaryColor,
                        onTap: onCamera,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.photo_library_outlined,
                        title: 'Gallery',
                        subtitle: 'Use an image',
                        color: AppTheme.secondaryColor,
                        onTap: onGallery,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onManual,
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text('Start with property details'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppTheme.borderColor),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 16),
                const _ProcessStrip(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CaptureLens extends StatelessWidget {
  final VoidCallback onTap;
  const _CaptureLens({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.22), width: 10),
          ),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.camera_alt_rounded,
                color: AppTheme.primaryColor, size: 42),
          ),
        ),
      ),
    );
  }
}

class _ProcessStrip extends StatelessWidget {
  const _ProcessStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      ('1', 'Capture'),
      ('2', 'Details'),
      ('3', 'Prospects'),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: items.map((item) {
          final index = items.indexOf(item);
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEFF2FF),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      item.$1,
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    item.$2,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (index != items.length - 1)
                  Container(
                    width: 12,
                    height: 1,
                    color: AppTheme.borderColor,
                    margin: const EdgeInsets.only(right: 6),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailsStep extends StatelessWidget {
  final File? image;
  final TextEditingController addressCtrl;
  final TextEditingController sqmCtrl;
  final TextEditingController bedroomsCtrl;
  final TextEditingController bathroomsCtrl;
  final TextEditingController budgetCtrl;
  final TextEditingController currentUseCtrl;
  final TextEditingController notesCtrl;
  final String propertyType;
  final String ownershipStatus;
  final String timeline;
  final bool saving;
  final String? error;
  final ValueChanged<String> onPropertyTypeChanged;
  final ValueChanged<String> onOwnershipChanged;
  final ValueChanged<String> onTimelineChanged;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  const _DetailsStep({
    required this.image,
    required this.addressCtrl,
    required this.sqmCtrl,
    required this.bedroomsCtrl,
    required this.bathroomsCtrl,
    required this.budgetCtrl,
    required this.currentUseCtrl,
    required this.notesCtrl,
    required this.propertyType,
    required this.ownershipStatus,
    required this.timeline,
    required this.saving,
    required this.error,
    required this.onPropertyTypeChanged,
    required this.onOwnershipChanged,
    required this.onTimelineChanged,
    required this.onBack,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _SheetHandle(),
        _StepHeader(
          title: 'Property Intelligence',
          subtitle: 'Add the signals the prospect engine should consider.',
          onBack: onBack,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (image != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        children: [
                          Image.file(image!,
                              height: 152,
                              width: double.infinity,
                              fit: BoxFit.cover),
                          const Positioned(
                            left: 12,
                            bottom: 12,
                            child: _MiniPill(
                              icon: Icons.check_circle_rounded,
                              label: 'Image ready',
                              color: AppTheme.secondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                _Field(
                  label: 'Address or location',
                  controller: addressCtrl,
                  hint: 'e.g. 12 Adeola Odeku, Victoria Island',
                  icon: Icons.location_on_outlined,
                ),
                const _SectionLabel('Property class'),
                _ChoiceGrid(
                  value: propertyType,
                  options: const [
                    _ChoiceOption(
                        'building', 'Building', Icons.home_work_outlined),
                    _ChoiceOption(
                        'apartment', 'Apartment', Icons.apartment_rounded),
                    _ChoiceOption(
                        'space', 'Open space', Icons.crop_16_9_rounded),
                    _ChoiceOption('land', 'Land', Icons.terrain_rounded),
                  ],
                  onChanged: onPropertyTypeChanged,
                ),
                Row(
                  children: [
                    Expanded(
                      child: _Field(
                        label: 'Size',
                        controller: sqmCtrl,
                        hint: 'sqm',
                        icon: Icons.square_foot_rounded,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Field(
                        label: 'Rooms',
                        controller: bedroomsCtrl,
                        hint: '0',
                        icon: Icons.bed_outlined,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Field(
                        label: 'Baths',
                        controller: bathroomsCtrl,
                        hint: '0',
                        icon: Icons.bathtub_outlined,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                _Field(
                  label: 'Current use',
                  controller: currentUseCtrl,
                  hint: _defaultCurrentUse(propertyType),
                  icon: Icons.assignment_outlined,
                ),
                _Field(
                  label: 'Budget range',
                  controller: budgetCtrl,
                  hint: 'e.g. NGN 5M - NGN 20M',
                  icon: Icons.account_balance_wallet_outlined,
                ),
                const _SectionLabel('Ownership'),
                _SegmentedRow(
                  value: ownershipStatus,
                  values: const ['owned', 'rented', 'prospect'],
                  onChanged: onOwnershipChanged,
                ),
                const SizedBox(height: 12),
                const _SectionLabel('Preferred timeline'),
                _SegmentedRow(
                  value: timeline,
                  values: const ['1-3 months', '3-6 months', '6-12 months'],
                  onChanged: onTimelineChanged,
                ),
                const SizedBox(height: 12),
                _Field(
                  label: 'Extra context',
                  controller: notesCtrl,
                  hint: 'Access road, target tenant, defects, nearby demand...',
                  icon: Icons.notes_rounded,
                  maxLines: 3,
                ),
                if (error != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppTheme.errorColor, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            error!,
                            style: const TextStyle(
                                color: AppTheme.errorColor, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: ElevatedButton.icon(
            onPressed: saving ? null : onSubmit,
            icon: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.auto_graph_rounded),
            label: Text(
                saving ? 'Preparing engine...' : 'Generate Smart Prospects'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
      ],
    );
  }
}

class _GeneratingStep extends StatefulWidget {
  final bool hasImage;
  final String address;
  const _GeneratingStep({required this.hasImage, required this.address});

  @override
  State<_GeneratingStep> createState() => _GeneratingStepState();
}

class _GeneratingStepState extends State<_GeneratingStep> {
  int _active = 0;
  Timer? _timer;

  final _steps = const [
    'Reading property signals',
    'Matching prospect sectors',
    'Pricing feasibility windows',
    'Building action plan',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 520), (_) {
      if (!mounted) return;
      setState(() => _active = (_active + 1) % _steps.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      child: Column(
        children: [
          const _SheetHandle(),
          const Spacer(),
          Container(
            width: 118,
            height: 118,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.28),
                  blurRadius: 30,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: const Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 74,
                  height: 74,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                ),
                Icon(Icons.psychology_rounded, color: Colors.white, size: 34),
              ],
            ),
          ),
          const SizedBox(height: 26),
          const Text(
            'Generating prospect intelligence',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.address.isEmpty
                ? 'Analyzing property context'
                : widget.address,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              children: _steps.map((step) {
                final active = _steps.indexOf(step) == _active;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: active
                              ? AppTheme.secondaryColor
                              : const Color(0xFFE9ECF4),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          active ? Icons.flash_on_rounded : Icons.check_rounded,
                          size: 13,
                          color: active ? Colors.white : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          step,
                          style: TextStyle(
                            color: active
                                ? AppTheme.textPrimary
                                : AppTheme.textSecondary,
                            fontSize: 13,
                            fontWeight:
                                active ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _ResultsStep extends StatelessWidget {
  final _ProspectGenerationResult result;
  final _PropertyProspect? selectedProspect;
  final _ProspectSector activeSector;
  final File? image;
  final String address;
  final VoidCallback onClose;
  final VoidCallback onNew;
  final ValueChanged<_ProspectSector> onSectorChanged;
  final ValueChanged<_PropertyProspect> onProspectSelected;

  const _ResultsStep({
    required this.result,
    required this.selectedProspect,
    required this.activeSector,
    required this.image,
    required this.address,
    required this.onClose,
    required this.onNew,
    required this.onSectorChanged,
    required this.onProspectSelected,
  });

  @override
  Widget build(BuildContext context) {
    final prospects = activeSector == _ProspectSector.valueMaximization
        ? result.sectors.valueMaximization
        : result.sectors.alternativeUses;

    return Column(
      children: [
        const _SheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 12, 8),
          child: Row(
            children: [
              const _BrandMark(icon: Icons.insights_rounded),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prospect Results',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Feasibility, revenue, cost and action plan',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onNew,
                icon: const Icon(Icons.refresh_rounded,
                    color: AppTheme.textSecondary),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded,
                    color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SummaryPanel(result: result, image: image, address: address),
                const SizedBox(height: 14),
                _InsightBand(insights: result.insights),
                const SizedBox(height: 14),
                _SectorSwitch(
                    activeSector: activeSector, onChanged: onSectorChanged),
                const SizedBox(height: 12),
                SizedBox(
                  height: 170,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: prospects.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final prospect = prospects[index];
                      return _ProspectCard(
                        prospect: prospect,
                        selected: prospect.id == selectedProspect?.id,
                        onTap: () => onProspectSelected(prospect),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                if (selectedProspect != null)
                  _ProspectDetails(prospect: selectedProspect!),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  final _ProspectGenerationResult result;
  final File? image;
  final String address;

  const _SummaryPanel(
      {required this.result, required this.image, required this.address});

  @override
  Widget build(BuildContext context) {
    final top = result.summary.topRecommendation;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (image != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(image!,
                      width: 82, height: 82, fit: BoxFit.cover),
                )
              else
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.home_work_rounded,
                      color: Colors.white, size: 34),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MiniPill(
                      icon: Icons.verified_rounded,
                      label:
                          '${result.summary.totalProspects} prospects generated',
                      color: AppTheme.secondaryColor,
                      light: true,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      address.isEmpty ? top.title : address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Top pick: ${top.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Avg score',
                  value: '${result.summary.averageFeasibility}%',
                  icon: Icons.speed_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Revenue',
                  value:
                      '${_formatMoney(result.summary.potentialRevenueMin)} - ${_formatMoney(result.summary.potentialRevenueMax)}',
                  icon: Icons.trending_up_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricTile(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.secondaryColor, size: 18),
          const SizedBox(height: 8),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.66), fontSize: 10)),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _InsightBand extends StatelessWidget {
  final _AnalysisInsights insights;
  const _InsightBand({required this.insights});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Signal board',
            style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 13),
          ),
          const SizedBox(height: 10),
          _InsightRow(
              icon: Icons.add_chart_rounded,
              text: insights.propertyStrengths.first),
          _InsightRow(
              icon: Icons.storefront_rounded,
              text: insights.marketOpportunities.first),
          _InsightRow(
              icon: Icons.rule_rounded, text: insights.considerations.first),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InsightRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.secondaryColor, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _SectorSwitch extends StatelessWidget {
  final _ProspectSector activeSector;
  final ValueChanged<_ProspectSector> onChanged;

  const _SectorSwitch({required this.activeSector, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEFF6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SectorButton(
              label: 'Value Max',
              active: activeSector == _ProspectSector.valueMaximization,
              onTap: () => onChanged(_ProspectSector.valueMaximization),
            ),
          ),
          Expanded(
            child: _SectorButton(
              label: 'Alternative Uses',
              active: activeSector == _ProspectSector.alternativeUses,
              onTap: () => onChanged(_ProspectSector.alternativeUses),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectorButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SectorButton(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? AppTheme.primaryColor : AppTheme.textSecondary,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ProspectCard extends StatelessWidget {
  final _PropertyProspect prospect;
  final bool selected;
  final VoidCallback onTap;

  const _ProspectCard(
      {required this.prospect, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 235,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppTheme.primaryColor : AppTheme.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ScoreRing(
                    score: prospect.feasibilityScore, selected: selected),
                const Spacer(),
                _Tag(label: prospect.complexity, selected: selected),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              prospect.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white : AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_formatMoney(prospect.estimatedRevenueMin)} - ${_formatMoney(prospect.estimatedRevenueMax)} ${prospect.revenueTimeframe}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? Colors.white.withValues(alpha: 0.76)
                    : AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
            const Spacer(),
            LinearProgressIndicator(
              value: prospect.feasibilityScore / 100,
              minHeight: 5,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: selected
                  ? Colors.white.withValues(alpha: 0.16)
                  : const Color(0xFFE9ECF4),
              color: selected ? AppTheme.secondaryColor : AppTheme.primaryColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProspectDetails extends StatelessWidget {
  final _PropertyProspect prospect;

  const _ProspectDetails({required this.prospect});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prospect.title,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      prospect.description,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _ScoreRing(
                  score: prospect.feasibilityScore,
                  selected: false,
                  large: true),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DetailMetric(
                  icon: Icons.trending_up_rounded,
                  label: 'Revenue',
                  value:
                      '${_formatMoney(prospect.estimatedRevenueMin)} - ${_formatMoney(prospect.estimatedRevenueMax)}',
                  helper: prospect.revenueTimeframe,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DetailMetric(
                  icon: Icons.payments_outlined,
                  label: 'Cost',
                  value:
                      '${_formatMoney(prospect.estimatedCostMin)} - ${_formatMoney(prospect.estimatedCostMax)}',
                  helper: prospect.totalDuration,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _TimelineStrip(prospect: prospect),
          const SizedBox(height: 16),
          _ListBlock(
              title: 'Benefits',
              icon: Icons.done_all_rounded,
              items: prospect.benefits),
          _ListBlock(
              title: 'Risks',
              icon: Icons.warning_amber_rounded,
              items: prospect.risks),
          _ListBlock(
              title: 'Next steps',
              icon: Icons.route_rounded,
              items: prospect.nextSteps),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children:
                prospect.tags.map((tag) => _SoftChip(label: tag)).toList(),
          ),
        ],
      ),
    );
  }
}

class _TimelineStrip extends StatelessWidget {
  final _PropertyProspect prospect;
  const _TimelineStrip({required this.prospect});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child:
                _TimelineItem(label: 'Plan', value: prospect.planningDuration)),
        const SizedBox(width: 8),
        Expanded(
            child: _TimelineItem(
                label: 'Execute', value: prospect.executionDuration)),
        const SizedBox(width: 8),
        Expanded(
            child: _TimelineItem(
                label: 'Total', value: prospect.totalDuration, strong: true)),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _TimelineItem(
      {required this.label, required this.value, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: strong
            ? AppTheme.secondaryColor.withValues(alpha: 0.10)
            : const Color(0xFFF5F6FA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: strong ? AppTheme.secondaryColor : AppTheme.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ListBlock extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;

  const _ListBlock(
      {required this.title, required this.icon, required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: AppTheme.primaryColor),
              const SizedBox(width: 7),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          ...items.take(3).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('- ',
                          style: TextStyle(
                              color: AppTheme.secondaryColor,
                              fontWeight: FontWeight.w900)),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                              height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String helper;

  const _DetailMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.helper,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 18),
          const SizedBox(height: 8),
          Text(label,
              style:
                  const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 12),
          ),
          Text(helper,
              style:
                  const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final int maxLines;

  const _Field({
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 7),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 19, color: AppTheme.textSecondary),
              hintText: hint,
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: AppTheme.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: AppTheme.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide:
                    const BorderSide(color: AppTheme.primaryColor, width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9, top: 2),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _ChoiceOption {
  final String value;
  final String label;
  final IconData icon;
  const _ChoiceOption(this.value, this.label, this.icon);
}

class _ChoiceGrid extends StatelessWidget {
  final String value;
  final List<_ChoiceOption> options;
  final ValueChanged<String> onChanged;

  const _ChoiceGrid(
      {required this.value, required this.options, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: options.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        childAspectRatio: 2.8,
      ),
      itemBuilder: (context, index) {
        final option = options[index];
        final active = value == option.value;
        return InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => onChanged(option.value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: active ? AppTheme.primaryColor : Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                  color: active ? AppTheme.primaryColor : AppTheme.borderColor),
            ),
            child: Row(
              children: [
                Icon(option.icon,
                    color: active ? Colors.white : AppTheme.primaryColor,
                    size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    option.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? Colors.white : AppTheme.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SegmentedRow extends StatelessWidget {
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;

  const _SegmentedRow(
      {required this.value, required this.values, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: values.map((item) {
          final active = value == item;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => onChanged(item),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: active ? AppTheme.primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: active
                          ? AppTheme.primaryColor
                          : AppTheme.borderColor),
                ),
                child: Text(
                  item[0].toUpperCase() + item.substring(1),
                  style: TextStyle(
                    color: active ? Colors.white : AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onBack;

  const _StepHeader(
      {required this.title, required this.subtitle, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 18, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 18, color: AppTheme.textPrimary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  final IconData icon;
  const _BrandMark({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppTheme.primaryColor, AppTheme.primaryDark]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: Colors.white, size: 21),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool light;

  const _MiniPill({
    required this.icon,
    required this.label,
    required this.color,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: light ? Colors.white.withValues(alpha: 0.12) : Colors.white,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: light ? Colors.white : AppTheme.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  final int score;
  final bool selected;
  final bool large;

  const _ScoreRing(
      {required this.score, required this.selected, this.large = false});

  @override
  Widget build(BuildContext context) {
    final size = large ? 62.0 : 48.0;
    final color = selected ? AppTheme.secondaryColor : AppTheme.primaryColor;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: score / 100,
            strokeWidth: large ? 6 : 5,
            color: color,
            backgroundColor: selected
                ? Colors.white.withValues(alpha: 0.15)
                : const Color(0xFFE9ECF4),
          ),
          Text(
            '$score%',
            style: TextStyle(
              color: selected ? Colors.white : AppTheme.textPrimary,
              fontSize: large ? 13 : 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final bool selected;
  const _Tag({required this.label, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.14)
            : const Color(0xFFF1F3F8),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : AppTheme.textSecondary,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _SoftChip extends StatelessWidget {
  final String label;
  const _SoftChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.primaryColor,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ProspectFormData {
  final String address;
  final String propertyType;
  final double? squareMeters;
  final int? bedrooms;
  final double? bathrooms;
  final String currentUse;
  final String ownershipStatus;
  final String budget;
  final String timeline;
  final String additionalInfo;
  final String? imageUrl;

  const _ProspectFormData({
    required this.address,
    required this.propertyType,
    required this.squareMeters,
    required this.bedrooms,
    required this.bathrooms,
    required this.currentUse,
    required this.ownershipStatus,
    required this.budget,
    required this.timeline,
    required this.additionalInfo,
    required this.imageUrl,
  });
}

class _VisionLikeAnalysis {
  final String propertyType;
  final double confidence;
  final List<String> features;
  final String condition;
  final String architecturalStyle;

  const _VisionLikeAnalysis({
    required this.propertyType,
    required this.confidence,
    required this.features,
    required this.condition,
    required this.architecturalStyle,
  });

  factory _VisionLikeAnalysis.fromForm({
    required _ProspectFormData formData,
    required bool hasImage,
  }) {
    final features = <String>[
      _propertyTypeLabel(formData.propertyType),
      formData.ownershipStatus,
      formData.timeline,
    ];

    if ((formData.squareMeters ?? 0) >= 300) features.add('large footprint');
    if ((formData.bedrooms ?? 0) >= 4) features.add('multi-room layout');
    if (formData.additionalInfo.toLowerCase().contains('road')) {
      features.add('access road');
    }
    if (formData.additionalInfo.toLowerCase().contains('renovat')) {
      features.add('renovation signal');
    }
    if (hasImage) features.add('visual evidence available');

    return _VisionLikeAnalysis(
      propertyType: formData.propertyType,
      confidence: hasImage ? 0.86 : 0.72,
      features: features,
      condition: formData.additionalInfo.toLowerCase().contains('old')
          ? 'needs upgrade'
          : 'marketable',
      architecturalStyle:
          formData.propertyType == 'land' ? 'open parcel' : 'urban property',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'propertyType': propertyType,
      'confidence': confidence,
      'features': features,
      'condition': condition,
      'architecturalStyle': architecturalStyle,
    };
  }
}

class _PropertyProspect {
  final String id;
  final String title;
  final String description;
  final String category;
  final int feasibilityScore;
  final int estimatedRevenueMin;
  final int estimatedRevenueMax;
  final String revenueTimeframe;
  final int estimatedCostMin;
  final int estimatedCostMax;
  final List<String> costBreakdown;
  final String planningDuration;
  final String executionDuration;
  final String totalDuration;
  final List<String> requirements;
  final List<String> benefits;
  final List<String> risks;
  final List<String> nextSteps;
  final String marketDemand;
  final String complexity;
  final List<String> tags;

  const _PropertyProspect({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.feasibilityScore,
    required this.estimatedRevenueMin,
    required this.estimatedRevenueMax,
    required this.revenueTimeframe,
    required this.estimatedCostMin,
    required this.estimatedCostMax,
    required this.costBreakdown,
    required this.planningDuration,
    required this.executionDuration,
    required this.totalDuration,
    required this.requirements,
    required this.benefits,
    required this.risks,
    required this.nextSteps,
    required this.marketDemand,
    required this.complexity,
    required this.tags,
  });
}

class _ProspectSectors {
  final List<_PropertyProspect> valueMaximization;
  final List<_PropertyProspect> alternativeUses;

  const _ProspectSectors({
    required this.valueMaximization,
    required this.alternativeUses,
  });
}

class _ProspectSummary {
  final int totalProspects;
  final _PropertyProspect topRecommendation;
  final int averageFeasibility;
  final int potentialRevenueMin;
  final int potentialRevenueMax;

  const _ProspectSummary({
    required this.totalProspects,
    required this.topRecommendation,
    required this.averageFeasibility,
    required this.potentialRevenueMin,
    required this.potentialRevenueMax,
  });
}

class _AnalysisInsights {
  final List<String> propertyStrengths;
  final List<String> marketOpportunities;
  final List<String> considerations;

  const _AnalysisInsights({
    required this.propertyStrengths,
    required this.marketOpportunities,
    required this.considerations,
  });
}

class _ProspectGenerationResult {
  final List<_PropertyProspect> prospects;
  final _ProspectSectors sectors;
  final _ProspectSummary summary;
  final _AnalysisInsights insights;
  final DateTime generatedAt;

  const _ProspectGenerationResult({
    required this.prospects,
    required this.sectors,
    required this.summary,
    required this.insights,
    required this.generatedAt,
  });
}

class _ProspectEngine {
  _ProspectGenerationResult generate({
    required _ProspectFormData formData,
    required _VisionLikeAnalysis analysis,
  }) {
    final sizeBoost =
        ((formData.squareMeters ?? 120) / 80).clamp(0, 12).round();
    final roomBoost = ((formData.bedrooms ?? 2) * 2).clamp(0, 8);
    final imageBoost =
        analysis.features.contains('visual evidence available') ? 4 : 0;
    final baseBoost = sizeBoost + roomBoost + imageBoost;

    final valueMax = _valueMaxProspects(formData, baseBoost);
    final alternative = _alternativeUseProspects(formData, baseBoost);
    final all = [...valueMax, ...alternative];
    final top = all.reduce((best, item) =>
        item.feasibilityScore > best.feasibilityScore ? item : best);
    final average =
        (all.fold<int>(0, (sum, item) => sum + item.feasibilityScore) /
                all.length)
            .round();

    return _ProspectGenerationResult(
      prospects: all,
      sectors: _ProspectSectors(
          valueMaximization: valueMax, alternativeUses: alternative),
      summary: _ProspectSummary(
        totalProspects: all.length,
        topRecommendation: top,
        averageFeasibility: average,
        potentialRevenueMin:
            all.map((item) => item.estimatedRevenueMin).reduce(min),
        potentialRevenueMax:
            all.map((item) => item.estimatedRevenueMax).reduce(max),
      ),
      insights: _AnalysisInsights(
        propertyStrengths: [
          '${_propertyTypeLabel(formData.propertyType)} with ${analysis.features.take(3).join(', ')} signals.',
          'Ownership marked as ${formData.ownershipStatus}; this shapes execution options.',
          'Preferred timeline: ${formData.timeline}.',
        ],
        marketOpportunities: [
          '${all.length} viable prospects found across value maximization and alternative use.',
          'Highest opportunity: ${top.title} at ${top.feasibilityScore}% feasibility.',
          'Revenue window spans ${_formatMoney(all.map((item) => item.estimatedRevenueMin).reduce(min))} to ${_formatMoney(all.map((item) => item.estimatedRevenueMax).reduce(max))}.',
        ],
        considerations: [
          'Validate permits, access, utilities and market demand before committing capital.',
          'Use professional valuation before final pricing or investor presentation.',
          'Budget range entered: ${formData.budget}.',
        ],
      ),
      generatedAt: DateTime.now(),
    );
  }

  List<_PropertyProspect> _valueMaxProspects(
      _ProspectFormData data, int boost) {
    final multiplier = data.propertyType == 'land' ? 1.15 : 1.0;
    return [
      _prospect(
        id: 'vm-renovation',
        title: 'Targeted Value Upgrade',
        description:
            'Modernize the property through high-impact fixes, refreshed finishes, lighting, frontage improvements and rent-ready repairs.',
        category: 'investment',
        score: 80 + boost,
        revenueMin: (450000 * multiplier).round(),
        revenueMax: (1800000 * multiplier).round(),
        costMin: 900000,
        costMax: 3600000,
        timeframe: 'annually',
        planning: '1-2 weeks',
        execution: '6-10 weeks',
        total: '2-3 months',
        costBreakdown: [
          'Repairs and finishes',
          'Lighting and fixtures',
          'Frontage and staging'
        ],
        requirements: [
          'Condition assessment',
          'Contractor quotes',
          'Scope and budget control'
        ],
        benefits: [
          'Improves rental yield',
          'Raises resale appeal',
          'Fastest value unlock'
        ],
        risks: ['Cost overruns', 'Hidden defects', 'Contractor delays'],
        nextSteps: [
          'Inspect defects',
          'Price three contractors',
          'Prioritize visible upgrades'
        ],
        demand: 'high',
        complexity: 'moderate',
        tags: ['value-add', 'renovation', 'yield'],
      ),
      _prospect(
        id: 'vm-lease',
        title: 'Premium Lease Positioning',
        description:
            'Package the property for better tenants using pricing research, staged media, clear terms and professional listing collateral.',
        category: 'residential',
        score: 76 + boost,
        revenueMin: 600000,
        revenueMax: 2200000,
        costMin: 180000,
        costMax: 720000,
        timeframe: 'annually',
        planning: '1 week',
        execution: '2-4 weeks',
        total: '1 month',
        costBreakdown: [
          'Staging',
          'Photography',
          'Listing and agent activation'
        ],
        requirements: [
          'Comparable rent check',
          'Tenant criteria',
          'Viewing schedule'
        ],
        benefits: [
          'Better tenant quality',
          'Lower vacancy period',
          'Cleaner cash flow'
        ],
        risks: ['Pricing too high', 'Tenant default', 'Maintenance exposure'],
        nextSteps: [
          'Review area rents',
          'Stage strongest rooms',
          'Publish premium listing'
        ],
        demand: 'high',
        complexity: 'simple',
        tags: ['leasing', 'income', 'positioning'],
      ),
      _prospect(
        id: 'vm-efficiency',
        title: 'Operating Cost Reduction',
        description:
            'Reduce recurring costs through solar readiness, water control, durable fittings, security lighting and smart access points.',
        category: 'development',
        score: 70 + boost,
        revenueMin: 180000,
        revenueMax: 780000,
        costMin: 420000,
        costMax: 1700000,
        timeframe: 'annually',
        planning: '2-3 weeks',
        execution: '4-8 weeks',
        total: '2 months',
        costBreakdown: [
          'Power upgrades',
          'Water and plumbing checks',
          'Security and access'
        ],
        requirements: ['Utility audit', 'Vendor selection', 'Warranty review'],
        benefits: [
          'Lower running costs',
          'Stronger tenant retention',
          'Improved asset quality'
        ],
        risks: [
          'Equipment failure',
          'Installation quality',
          'Payback uncertainty'
        ],
        nextSteps: [
          'Run utility audit',
          'Get equipment quote',
          'Plan phased rollout'
        ],
        demand: 'medium',
        complexity: 'moderate',
        tags: ['efficiency', 'solar', 'operations'],
      ),
      _prospect(
        id: 'vm-documentation',
        title: 'Title and Market Readiness Pack',
        description:
            'Prepare a professional sale or investment pack with clean documents, inspection notes, media and pricing evidence.',
        category: 'investment',
        score: 74 + boost,
        revenueMin: 250000,
        revenueMax: 1200000,
        costMin: 120000,
        costMax: 650000,
        timeframe: 'per transaction',
        planning: '1-2 weeks',
        execution: '2-3 weeks',
        total: '1 month',
        costBreakdown: [
          'Document checks',
          'Inspection report',
          'Media and valuation'
        ],
        requirements: [
          'Ownership documents',
          'Valuation input',
          'Disclosure notes'
        ],
        benefits: [
          'Faster buyer trust',
          'Improved negotiation power',
          'Cleaner due diligence'
        ],
        risks: ['Document gaps', 'Valuation mismatch', 'Legal review delays'],
        nextSteps: [
          'Gather documents',
          'Book inspection',
          'Prepare valuation summary'
        ],
        demand: 'medium',
        complexity: 'simple',
        tags: ['documents', 'sale-ready', 'valuation'],
      ),
    ];
  }

  List<_PropertyProspect> _alternativeUseProspects(
      _ProspectFormData data, int boost) {
    final landMode = data.propertyType == 'land';
    return [
      _prospect(
        id: 'au-shortlet',
        title: landMode ? 'Container Retail Court' : 'Short-let Conversion',
        description: landMode
            ? 'Use modular kiosks or containers to create a low-capex retail court for food, services and quick commerce.'
            : 'Convert the property into a furnished short-stay rental for business visitors, relocation clients and local travel.',
        category: 'commercial',
        score: landMode ? 72 + boost : 82 + boost,
        revenueMin: landMode ? 180000 : 220000,
        revenueMax: landMode ? 850000 : 1200000,
        costMin: landMode ? 900000 : 450000,
        costMax: landMode ? 4200000 : 2200000,
        timeframe: 'monthly',
        planning: '3-4 weeks',
        execution: '4-8 weeks',
        total: '2 months',
        costBreakdown: landMode
            ? ['Site clearing', 'Modular stalls', 'Power and security']
            : ['Furniture', 'Guest utilities', 'Listing setup'],
        requirements: [
          'Local demand check',
          'Operating rules',
          'Insurance cover'
        ],
        benefits: [
          'Higher monthly upside',
          'Flexible usage',
          'Brandable offer'
        ],
        risks: [
          'Operational intensity',
          'Guest or tenant churn',
          'Regulatory changes'
        ],
        nextSteps: [
          'Study competitors',
          'Create budget',
          'Define operating partner'
        ],
        demand: 'high',
        complexity: 'moderate',
        tags: landMode
            ? ['retail', 'modular', 'land-use']
            : ['short-let', 'hospitality', 'cashflow'],
      ),
      _prospect(
        id: 'au-workspace',
        title: 'Micro Workspace or Studio',
        description:
            'Create compact work booths, creator studios or professional rooms for freelancers, agents, consultants and small teams.',
        category: 'commercial',
        score: 74 + boost,
        revenueMin: 150000,
        revenueMax: 700000,
        costMin: 500000,
        costMax: 1800000,
        timeframe: 'monthly',
        planning: '2-4 weeks',
        execution: '5-8 weeks',
        total: '2-3 months',
        costBreakdown: ['Partitioning', 'Internet and power', 'Furniture'],
        requirements: ['Reliable power', 'Internet access', 'Booking model'],
        benefits: ['Recurring users', 'Low unit sizes', 'Community effect'],
        risks: ['Demand concentration', 'Noise control', 'Fit-out wear'],
        nextSteps: ['Survey users nearby', 'Design layout', 'Pilot two rooms'],
        demand: 'high',
        complexity: 'moderate',
        tags: ['workspace', 'studio', 'remote-work'],
      ),
      _prospect(
        id: 'au-storage',
        title: 'Secure Storage Node',
        description:
            'Position the property as a secure storage point for small businesses, building materials, e-commerce inventory or household items.',
        category: 'mixed-use',
        score: 69 + boost,
        revenueMin: 120000,
        revenueMax: 480000,
        costMin: 260000,
        costMax: 1200000,
        timeframe: 'monthly',
        planning: '1-2 weeks',
        execution: '3-6 weeks',
        total: '1-2 months',
        costBreakdown: [
          'Security system',
          'Shelving or cages',
          'Access control'
        ],
        requirements: ['Security plan', 'Inventory rules', 'Access log'],
        benefits: [
          'Steady demand',
          'Low fit-out complexity',
          'Scalable partitions'
        ],
        risks: ['Security liability', 'Insurance needs', 'Zoning limits'],
        nextSteps: [
          'Check zoning',
          'Price security setup',
          'Define storage packages'
        ],
        demand: 'medium',
        complexity: 'simple',
        tags: ['storage', 'logistics', 'secure'],
      ),
      _prospect(
        id: 'au-event',
        title: 'Pop-up Event and Activation Space',
        description:
            'Offer the property for brand activations, workshops, shoots, small events, training sessions or weekend markets.',
        category: 'commercial',
        score: 66 + boost,
        revenueMin: 80000,
        revenueMax: 500000,
        costMin: 350000,
        costMax: 1600000,
        timeframe: 'per event',
        planning: '3-5 weeks',
        execution: '4-8 weeks',
        total: '2-3 months',
        costBreakdown: ['Space finishing', 'Lighting', 'Guest utilities'],
        requirements: [
          'Event guidelines',
          'Noise and parking plan',
          'Cleaning support'
        ],
        benefits: [
          'High per-use revenue',
          'Flexible calendar',
          'Marketing visibility'
        ],
        risks: ['Seasonal demand', 'Damage control', 'Permit requirements'],
        nextSteps: [
          'Map event demand',
          'Create house rules',
          'Build booking package'
        ],
        demand: 'medium',
        complexity: 'complex',
        tags: ['events', 'pop-up', 'activation'],
      ),
    ];
  }

  _PropertyProspect _prospect({
    required String id,
    required String title,
    required String description,
    required String category,
    required int score,
    required int revenueMin,
    required int revenueMax,
    required int costMin,
    required int costMax,
    required String timeframe,
    required String planning,
    required String execution,
    required String total,
    required List<String> costBreakdown,
    required List<String> requirements,
    required List<String> benefits,
    required List<String> risks,
    required List<String> nextSteps,
    required String demand,
    required String complexity,
    required List<String> tags,
  }) {
    return _PropertyProspect(
      id: id,
      title: title,
      description: description,
      category: category,
      feasibilityScore: score.clamp(35, 96).toInt(),
      estimatedRevenueMin: revenueMin,
      estimatedRevenueMax: revenueMax,
      revenueTimeframe: timeframe,
      estimatedCostMin: costMin,
      estimatedCostMax: costMax,
      costBreakdown: costBreakdown,
      planningDuration: planning,
      executionDuration: execution,
      totalDuration: total,
      requirements: requirements,
      benefits: benefits,
      risks: risks,
      nextSteps: nextSteps,
      marketDemand: demand,
      complexity: complexity,
      tags: tags,
    );
  }
}
