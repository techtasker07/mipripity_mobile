import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../models/documentation_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/verification_provider.dart';
import 'boundary_coordinate_picker_screen.dart';

class CreateVerificationScreen extends StatefulWidget {
  final String? initialServiceId;
  final String? initialServiceType;

  const CreateVerificationScreen({
    super.key,
    this.initialServiceId,
    this.initialServiceType,
  });

  @override
  State<CreateVerificationScreen> createState() =>
      _CreateVerificationScreenState();
}

class _CreateVerificationScreenState extends State<CreateVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _applicantNameController = TextEditingController();
  final _applicantEmailController = TextEditingController();
  final _applicantPhoneController = TextEditingController();
  final _propertyTitleController = TextEditingController();
  final _propertyAddressController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _coordinatesController = TextEditingController();
  final _landAreaController = TextEditingController();
  final _areaSqftController = TextEditingController();
  final _sellerNameController = TextEditingController();
  final _sellerContactController = TextEditingController();
  final _nameOnSurveyController = TextEditingController();
  final _surveyNumberController = TextEditingController();
  final _surveyorNameController = TextEditingController();
  final _surveyPointsController = TextEditingController();
  final _deedRegistrationController = TextEditingController();
  final _deedDateController = TextEditingController();
  final _rootTitleController = TextEditingController();
  final _excisionNumberController = TextEditingController();
  final _gazetteDateController = TextEditingController();
  final _gazettePublicationController = TextEditingController();
  final _familyCommunityController = TextEditingController();
  final _plotAllocationController = TextEditingController();
  final _descriptionController = TextEditingController();

  late DocumentationService _selectedService;
  late String _selectedServiceType;
  String _selectedLga = DocumentationServices.lagosLgas.first;
  String _selectedPropertyStatus = 'Individual';
  String _selectedTariffApplicantType = 'Individual';
  String _coordinateCaptureMethod = 'device';
  int _manualPointCount = 2;
  List<PropertyBoundaryPoint> _boundaryPoints = [];
  final List<TextEditingController> _manualLatControllers =
      List.generate(4, (_) => TextEditingController());
  final List<TextEditingController> _manualLngControllers =
      List.generate(4, (_) => TextEditingController());
  bool _isSubmitting = false;
  final List<XFile> _documents = [];

  @override
  void initState() {
    super.initState();
    _selectedService =
        DocumentationServices.byId(widget.initialServiceId ?? 'acquisition');
    _selectedServiceType = widget.initialServiceType != null &&
            _selectedService.serviceTypes.contains(widget.initialServiceType)
        ? widget.initialServiceType!
        : _selectedService.serviceTypes.isNotEmpty
            ? _selectedService.serviceTypes.first
            : '';
    if (_isVerificationFlow) {
      _coordinateCaptureMethod = 'manual';
    }
    _landAreaController.addListener(_refreshEstimate);
  }

  @override
  void dispose() {
    _applicantNameController.dispose();
    _applicantEmailController.dispose();
    _applicantPhoneController.dispose();
    _propertyTitleController.dispose();
    _propertyAddressController.dispose();
    _ownerNameController.dispose();
    _coordinatesController.dispose();
    _landAreaController.dispose();
    _areaSqftController.dispose();
    _sellerNameController.dispose();
    _sellerContactController.dispose();
    _nameOnSurveyController.dispose();
    _surveyNumberController.dispose();
    _surveyorNameController.dispose();
    _surveyPointsController.dispose();
    _deedRegistrationController.dispose();
    _deedDateController.dispose();
    _rootTitleController.dispose();
    _excisionNumberController.dispose();
    _gazetteDateController.dispose();
    _gazettePublicationController.dispose();
    _familyCommunityController.dispose();
    _plotAllocationController.dispose();
    _descriptionController.dispose();
    for (final controller in _manualLatControllers) {
      controller.dispose();
    }
    for (final controller in _manualLngControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _refreshEstimate() {
    if (mounted) setState(() {});
  }

  bool get _isVerificationFlow {
    final type = _selectedServiceType.toLowerCase();
    return type.contains('verification') ||
        type.contains('verify') ||
        type.contains('chart existing');
  }

  bool get _isLandInformationSearch =>
      _selectedServiceType.toLowerCase().contains('land information search');

  bool get _needsSurveyorName =>
      _selectedService.id == 'survey-plan' ||
      _selectedServiceType.toLowerCase().contains('survey');

  String get _activeProcessingTime => _isLandInformationSearch
      ? '3-7 working days'
      : _isVerificationFlow
          ? 'Under 48 hours'
          : _selectedService.processingTime;

  Future<void> _pickDocuments() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage();
    if (images.isEmpty) return;

    setState(() {
      _documents.addAll(images);
    });
  }

  Future<void> _submitRequest() async {
    if (!_selectedService.isAvailable) {
      _showMessage('This documentation service is coming soon.', isError: true);
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_documents.isEmpty && !_isLandInformationSearch) {
      _showMessage('Please upload at least one supporting document.',
          isError: true);
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.currentUser == null) {
      _showMessage('Please sign in to submit a documentation request.',
          isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    final provider = Provider.of<VerificationProvider>(context, listen: false);

    List<String> documentPaths;
    try {
      documentPaths = await _uploadDocuments(auth.currentUser!.id);
    } catch (error) {
      if (mounted) setState(() => _isSubmitting = false);
      _showMessage('Could not securely upload your documents: $error',
          isError: true);
      return;
    }

    final success = await provider.submitVerificationRequest(
      userId: auth.currentUser!.id,
      verificationType: '${_selectedService.title} - $_selectedServiceType',
      propertyAddress: _propertyAddressController.text.trim(),
      propertyTitle: _propertyTitleController.text.trim().isEmpty
          ? '$_selectedServiceType request'
          : _propertyTitleController.text.trim(),
      ownerName: _ownerNameController.text.trim().isEmpty
          ? _applicantNameController.text.trim()
          : _ownerNameController.text.trim(),
      description: _buildRequestSummary(),
      documentUrls: documentPaths,
      serviceId: _selectedService.id,
      serviceType: _selectedServiceType,
      requestData: _requestData(),
      feeEstimate: _feeEstimateData(),
    );

    setState(() => _isSubmitting = false);
    if (!mounted) return;

    if (success) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: AppTheme.primaryColor),
              SizedBox(width: 10),
              Expanded(child: Text('Request Submitted')),
            ],
          ),
          content: Text(
            'Your ${_selectedService.title.toLowerCase()} request has been submitted. '
            'Expected processing time: $_activeProcessingTime.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      await provider.fetchUserVerifications(auth.currentUser!.id);
      if (mounted) Navigator.of(context).pop();
    } else {
      _showMessage(provider.error ?? 'Failed to submit request.',
          isError: true);
    }
  }

  String _buildRequestSummary() {
    final estimate = _estimate;
    final parts = <String>[
      'Service: ${_selectedService.title}',
      'Service type: $_selectedServiceType',
      'Applicant: ${_applicantNameController.text.trim()}',
      if (_applicantEmailController.text.trim().isNotEmpty)
        'Email: ${_applicantEmailController.text.trim()}',
      if (_applicantPhoneController.text.trim().isNotEmpty)
        'Phone: ${_applicantPhoneController.text.trim()}',
      if (_coordinatesController.text.trim().isNotEmpty)
        'Coordinates: ${_coordinatesController.text.trim()}',
      if (_landAreaController.text.trim().isNotEmpty)
        'Land/plot area: ${_landAreaController.text.trim()} sqm',
      if (_selectedService.id != 'acquisition' || _isLandInformationSearch)
        'LGA: $_selectedLga',
      if (_selectedService.id == 'survey-plan')
        'Property status: $_selectedPropertyStatus',
      if (_sellerNameController.text.trim().isNotEmpty)
        'Seller: ${_sellerNameController.text.trim()}',
      if (_sellerContactController.text.trim().isNotEmpty)
        'Seller contact: ${_sellerContactController.text.trim()}',
      if (_surveyNumberController.text.trim().isNotEmpty)
        'Existing survey/layout number: ${_surveyNumberController.text.trim()}',
      if (_nameOnSurveyController.text.trim().isNotEmpty)
        'Name on survey: ${_nameOnSurveyController.text.trim()}',
      if (_surveyorNameController.text.trim().isNotEmpty)
        'Surveyor: ${_surveyorNameController.text.trim()}',
      if (_surveyPointsController.text.trim().isNotEmpty)
        'Survey points: ${_surveyPointsController.text.trim()}',
      if (_deedRegistrationController.text.trim().isNotEmpty)
        'Deed registration/instrument no.: ${_deedRegistrationController.text.trim()}',
      if (_deedDateController.text.trim().isNotEmpty)
        'Date on deed: ${_deedDateController.text.trim()}',
      if (_rootTitleController.text.trim().isNotEmpty)
        'Root title reference: ${_rootTitleController.text.trim()}',
      if (_excisionNumberController.text.trim().isNotEmpty)
        'Excision/Gazette reference: ${_excisionNumberController.text.trim()}',
      if (_gazetteDateController.text.trim().isNotEmpty)
        'Gazette date: ${_gazetteDateController.text.trim()}',
      if (_gazettePublicationController.text.trim().isNotEmpty)
        'Gazette publication no.: ${_gazettePublicationController.text.trim()}',
      if (_familyCommunityController.text.trim().isNotEmpty)
        'Family/community: ${_familyCommunityController.text.trim()}',
      if (_plotAllocationController.text.trim().isNotEmpty)
        'Plot allocation: ${_plotAllocationController.text.trim()}',
      'Tariff applicant category: $_selectedTariffApplicantType',
      if (estimate != null)
        'Estimated total: ${DocumentationServices.formatCurrency(estimate.total)}',
      'Notes: ${_descriptionController.text.trim()}',
    ];

    return parts.join('\n');
  }

  Map<String, dynamic> _requestData() => {
        'schema_version': 1,
        'service': {
          'id': _selectedService.id,
          'name': _selectedService.title,
          'type': _selectedServiceType,
        },
        'applicant': {
          'full_name': _applicantNameController.text.trim(),
          'email': _applicantEmailController.text.trim(),
          'phone': _applicantPhoneController.text.trim(),
          'tariff_category': _selectedTariffApplicantType,
        },
        'property': {
          'title': _propertyTitleController.text.trim(),
          'address': _propertyAddressController.text.trim(),
          'coordinates': _coordinatesController.text.trim(),
          'coordinate_source': _coordinateCaptureMethod,
          'boundary_points':
              _boundaryPoints.map((point) => point.toJson()).toList(),
          'land_area_sqm': double.tryParse(_landAreaController.text),
          'land_area_sqft': double.tryParse(_areaSqftController.text),
          'lga': _selectedLga,
          'property_status': _selectedPropertyStatus,
        },
        'acquisition': {
          'owner_name': _ownerNameController.text.trim(),
          'seller_name': _sellerNameController.text.trim(),
          'seller_contact': _sellerContactController.text.trim(),
          'deed_registration_number': _deedRegistrationController.text.trim(),
          'deed_date': _deedDateController.text.trim(),
          'root_title_reference': _rootTitleController.text.trim(),
        },
        'land_information_search': {
          'enabled': _isLandInformationSearch,
          'known_owner': _ownerNameController.text.trim(),
          'seller_or_claimant': _sellerNameController.text.trim(),
          'document_or_instrument_number':
              _deedRegistrationController.text.trim(),
          'root_title_reference': _rootTitleController.text.trim(),
          'search_purpose': _descriptionController.text.trim(),
        },
        'gazette': {
          'excision_or_gazette_reference':
              _excisionNumberController.text.trim(),
          'gazette_date': _gazetteDateController.text.trim(),
          'publication_number': _gazettePublicationController.text.trim(),
          'family_or_community_name': _familyCommunityController.text.trim(),
          'plot_allocation_details': _plotAllocationController.text.trim(),
        },
        'survey': {
          'name_on_survey': _nameOnSurveyController.text.trim().isEmpty
              ? _ownerNameController.text.trim()
              : _nameOnSurveyController.text.trim(),
          'survey_number': _surveyNumberController.text.trim(),
          'surveyor_name': _surveyorNameController.text.trim(),
          'survey_points': _surveyPointsController.text.trim(),
        },
        'notes': _descriptionController.text.trim(),
      };

  Map<String, dynamic> _feeEstimateData() {
    final estimate = _estimate;
    return {
      'currency': 'NGN',
      'total': estimate?.total,
      'subtotal': estimate?.subtotal,
      'tax': estimate?.tax ?? 0,
      'items': estimate?.items
              .map((item) => {'label': item.key, 'amount': item.value})
              .toList() ??
          [],
      'tariff_source':
          'OSSG New Rate for Land and Charting Information, June 2026',
    };
  }

  Future<List<String>> _uploadDocuments(String userId) async {
    final storage =
        Supabase.instance.client.storage.from('verification-documents');
    final uploads = <String>[];
    for (var index = 0; index < _documents.length; index++) {
      final document = _documents[index];
      final extension = _documentExtension(document.name);
      final objectPath =
          '$userId/${DateTime.now().millisecondsSinceEpoch}_$index.$extension';
      await storage.uploadBinary(
        objectPath,
        await document.readAsBytes(),
        fileOptions: FileOptions(
          contentType: _documentContentType(extension),
          upsert: false,
        ),
      );
      uploads.add(objectPath);
    }
    return uploads;
  }

  String _documentExtension(String name) {
    final dot = name.lastIndexOf('.');
    return dot == -1 ? 'jpg' : name.substring(dot + 1).toLowerCase();
  }

  String _documentContentType(String extension) => switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };

  DocumentationFeeEstimate? get _estimate {
    return DocumentationServices.estimateFee(
      service: _selectedService,
      serviceType: _selectedServiceType,
      landArea: double.tryParse(_landAreaController.text),
      clientType: _selectedTariffApplicantType,
    );
  }

  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.primaryColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Documentation Request'),
        backgroundColor: AppTheme.surfaceColor,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSection(
              title: 'Applicant Information',
              icon: Icons.person_outline,
              children: [
                _buildTextField(_applicantNameController, 'Full Name',
                    required: true),
                _buildTextField(_applicantEmailController, 'Email Address',
                    keyboardType: TextInputType.emailAddress),
                _buildTextField(_applicantPhoneController, 'Phone Number',
                    keyboardType: TextInputType.phone),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLandInformationSearch) ...[
              _buildLandInformationSearchForm(),
              const SizedBox(height: 16),
              _buildEstimateCard(),
              const SizedBox(height: 16),
              _buildUploadSection(),
            ] else if (_isVerificationFlow) ...[
              _buildVerificationLeanForm(),
              const SizedBox(height: 16),
              _buildUploadSection(),
            ] else ...[
              _buildFreshApplicationForm(),
              _buildEstimateCard(),
              const SizedBox(height: 16),
              _buildUploadSection(),
              const SizedBox(height: 16),
              _buildSection(
                title: 'Additional Information',
                icon: Icons.notes_outlined,
                children: [
                  _buildTextField(
                    _descriptionController,
                    'Description/Notes',
                    required: true,
                    maxLines: 4,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitRequest,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_submitButtonLabel()),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  String _submitButtonLabel() {
    if (_isLandInformationSearch) {
      return 'Submit Land Search';
    }
    if (_selectedService.id == 'acquisition' &&
        _selectedServiceType.contains('Deed of Assignment')) {
      return 'Submit Deed of Assignment';
    }
    if (_selectedService.id == 'survey-plan' &&
        _selectedServiceType.contains('Chart')) {
      return 'Submit Charting Request';
    }
    return 'Submit Verification Request';
  }

  Widget _buildLandInformationSearchForm() {
    return Column(
      children: [
        _buildSection(
          title: 'Property Identity',
          icon: Icons.manage_search_rounded,
          children: [
            const Text(
              'Provide enough property details for a Land Information Search request covering ownership history, record trail, encumbrance indicators and official land information.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
                height: 1.42,
              ),
            ),
            const SizedBox(height: 14),
            _buildTextField(_propertyTitleController, 'Property title/name',
                required: true),
            _buildTextField(_propertyAddressController, 'Property address',
                required: true, maxLines: 2),
            _buildLgaDropdown(),
            _buildTextField(
              _coordinatesController,
              'Coordinates or boundary description',
              maxLines: 3,
            ),
            _buildTextField(
              _landAreaController,
              'Land/plot area (sqm)',
              required: true,
              keyboardType: TextInputType.number,
            ),
            _buildTariffApplicantDropdown(),
          ],
        ),
        const SizedBox(height: 16),
        _buildSection(
          title: 'Ownership Clues',
          icon: Icons.account_tree_outlined,
          children: [
            _buildTextField(_ownerNameController, 'Known owner/name on record'),
            _buildTextField(_sellerNameController, 'Seller or claimant name'),
            _buildTextField(
                _deedRegistrationController, 'Document/instrument number'),
            _buildTextField(_rootTitleController, 'Root title/reference'),
            _buildTextField(
              _descriptionController,
              'Purpose of search / extra notes',
              required: true,
              maxLines: 4,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVerificationLeanForm() {
    final isSurvey = _selectedService.id == 'survey-plan';
    return _buildSection(
      title:
          isSurvey ? 'Survey Verification Details' : 'Document Check Details',
      icon: Icons.fact_check_outlined,
      children: [
        const Text(
          'Verification is intentionally lean: submit the identity of the document, the property location, manual coordinates and a soft copy. The review target is under 48 hours.',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 11.5,
            height: 1.42,
          ),
        ),
        const SizedBox(height: 14),
        _buildTextField(
          _ownerNameController,
          isSurvey ? 'Name on survey/document' : 'Name on document',
          required: true,
        ),
        _buildTextField(
          isSurvey ? _surveyNumberController : _deedRegistrationController,
          isSurvey ? 'Survey/document number' : 'Document number',
          required: true,
        ),
        _buildTextField(
          _propertyAddressController,
          'Property location/address',
          required: true,
          maxLines: 2,
        ),
        _buildTextField(
          _coordinatesController,
          'Coordinates (manual entry)',
          required: true,
          maxLines: 3,
        ),
        if (_needsSurveyorName)
          _buildTextField(
            _surveyorNameController,
            'Surveyor name',
            required: isSurvey,
          ),
        _buildTextField(
          _descriptionController,
          'Brief history about the land',
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildFreshApplicationForm() {
    return Column(
      children: [
        _buildSection(
          title: 'Property Information',
          icon: Icons.home_work_outlined,
          children: [
            if (_selectedService.id == 'survey-plan')
              _buildPropertyStatusDropdown()
            else if (_selectedService.id != 'acquisition')
              _buildTextField(_propertyTitleController, 'Property Title/Name',
                  required: true),
            _buildTextField(_propertyAddressController, 'Property Address',
                required: true, maxLines: 2),
            if (_selectedService.id == 'acquisition' ||
                _selectedService.id == 'survey-plan' ||
                _selectedService.id == 'title-document' ||
                _selectedService.id == 'gazette')
              _buildCoordinatesField(required: false),
            _buildTextField(
              _landAreaController,
              _selectedService.id == 'survey-plan'
                  ? 'Plot Size (sqm)'
                  : 'Land Area (sqm)',
              required: true,
              keyboardType: TextInputType.number,
            ),
            if (_boundaryPoints.length == 4 ||
                _coordinateCaptureMethod == 'manual')
              _buildTextField(
                _areaSqftController,
                'Calculated Area (sqft)',
                keyboardType: TextInputType.number,
              ),
            _buildTariffApplicantDropdown(),
            if (_selectedService.id != 'acquisition') _buildLgaDropdown(),
          ],
        ),
        const SizedBox(height: 16),
        if (_selectedService.id == 'acquisition') _buildAcquisitionFields(),
        if (_selectedService.id == 'survey-plan') _buildSurveyFields(),
        if (_selectedService.id == 'title-document')
          _buildTitleDocumentFields(),
        if (_selectedService.id == 'gazette') _buildGazetteFields(),
      ],
    );
  }

  Widget _buildAcquisitionFields() {
    final isDeedVerification =
        _selectedServiceType.contains('Deed of Assignment');
    return Column(
      children: [
        _buildSection(
          title: 'Seller Information',
          icon: Icons.handshake_outlined,
          children: [
            _buildTextField(_ownerNameController, 'Owner Name'),
            _buildTextField(_sellerNameController, 'Seller Name'),
            _buildTextField(_sellerContactController, 'Seller Contact'),
          ],
        ),
        if (isDeedVerification) ...[
          const SizedBox(height: 16),
          _buildSection(
            title: 'Survey Plan Details',
            icon: Icons.map_outlined,
            children: [
              const Text(
                'Attach the survey identity for the property so the deed application can be tied to the correct parcel and boundary description.',
                style: TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 14),
              _buildTextField(_nameOnSurveyController, 'Name on Survey'),
              _buildTextField(
                  _surveyNumberController, 'Survey plan number and date'),
              _buildTextField(_surveyorNameController, 'Surveyor name'),
              _buildTextField(
                _surveyPointsController,
                'Survey coordinates / beacon points',
                maxLines: 4,
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSurveyFields() {
    final isExisting = _selectedServiceType.contains('Existing');
    final isVerification = _selectedServiceType.contains('Verify');
    final isCharting = _selectedServiceType.contains('Chart');

    return Column(
      children: [
        _buildSection(
          title: 'Survey Details',
          icon: Icons.map_outlined,
          children: [
            if (isCharting) ...[
              const Text(
                'Charting confirms whether the survey coordinates match the property boundaries and whether the land falls under acquisition, overlaps another parcel, or sits within restricted zones such as rights-of-way, drainage channels or utility corridors.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
            ],
            _buildTextField(_nameOnSurveyController, 'Name on Survey',
                required: isCharting),
            if (isExisting || isVerification || isCharting)
              _buildTextField(
                  _surveyNumberController, 'Survey plan number and date',
                  required: isCharting),
            if (isVerification || isCharting)
              _buildTextField(
                _surveyorNameController,
                isCharting
                    ? 'Surveyor name, license number, seal/signature'
                    : 'Surveyor Name',
                required: isCharting,
              ),
            if (isExisting || isCharting)
              _buildTextField(
                  _surveyPointsController,
                  isCharting
                      ? 'Beacon coordinates and dimension measurements'
                      : 'Survey Points/Coordinates',
                  required: isCharting,
                  maxLines: 4),
            if (isCharting)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Upload the survey plan copy, charting request letter, owner authorization letter, identification documents and any official payment receipt in the documents section.',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTitleDocumentFields() {
    return Column(
      children: [
        _buildSection(
          title: 'Title Document Details',
          icon: Icons.workspace_premium_outlined,
          children: [
            _buildTextField(_ownerNameController, 'Current Title Holder/Owner',
                required: true),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildGazetteFields() {
    final plotCheck = _selectedServiceType.contains('Plot Within');
    return Column(
      children: [
        _buildSection(
          title: 'Excision and Gazette Details',
          icon: Icons.newspaper_outlined,
          children: [
            const Text(
              'We compare the Gazette or excision claim against publication details, family/community authority and plot coordinates to confirm whether this specific plot falls within the released area.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            _buildTextField(
              _excisionNumberController,
              'Excision/Gazette reference number',
              required: true,
            ),
            _buildTextField(
              _gazetteDateController,
              'Gazette date',
              required: true,
            ),
            _buildTextField(
              _gazettePublicationController,
              'Gazette publication number',
            ),
            _buildTextField(
              _familyCommunityController,
              'Family/community name',
              required: true,
            ),
            _buildTextField(
              _plotAllocationController,
              plotCheck
                  ? 'Specific plot allocation within excision'
                  : 'Plot allocation details',
              required: plotCheck,
              maxLines: 2,
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildEstimateCard() {
    final estimate = _estimate;
    if (!_selectedService.isAvailable) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 0, bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calculate_outlined, color: AppTheme.secondaryColor),
              SizedBox(width: 10),
              Text(
                'Fee Estimate',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (estimate == null)
            const Text(
              'Enter the land or plot area to view the estimated documentation fee.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            )
          else ...[
            ...estimate.items.map((item) => _buildFeeRow(item.key, item.value)),
            if (estimate.tax > 0) _buildFeeRow('VAT', estimate.tax),
            const Divider(height: 20),
            _buildFeeRow('Total', estimate.total, isTotal: true),
            const SizedBox(height: 10),
            Text(
              _estimateNote,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 10, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUploadSection() {
    return _buildSection(
      title: 'Upload Documents',
      icon: Icons.cloud_upload_outlined,
      children: [
        Text(
          _isLandInformationSearch
              ? 'Optional: upload any survey, deed, receipt, allocation letter, title paper or photo that can help the search team identify the property record faster.'
              : _isVerificationFlow
                  ? 'Upload the soft copy of the document you want verified. Clear photos or scanned copies are acceptable for this request.'
                  : _selectedService.requirements.isEmpty
                      ? 'Supporting documents will be requested when this service becomes available.'
                      : 'Required: ${_selectedService.requirements.join(', ')}.',
          style: const TextStyle(
              color: AppTheme.textSecondary, fontSize: 12, height: 1.45),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _pickDocuments,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.25)),
            ),
            child: const Column(
              children: [
                Icon(Icons.add_photo_alternate_outlined,
                    color: AppTheme.primaryColor, size: 34),
                SizedBox(height: 8),
                Text(
                  'Tap to upload document images',
                  style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        if (_documents.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...List.generate(_documents.length, (index) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insert_drive_file_outlined,
                  color: AppTheme.primaryColor),
              title: Text(_documents[index].name,
                  style: const TextStyle(fontSize: 13)),
              trailing: IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => setState(() => _documents.removeAt(index)),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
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

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: required ? '$label *' : label),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter $label';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget _buildCoordinatesField({bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Property boundary coordinates',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text(
            'Device capture records all four property corners and calculates the area automatically. Existing coordinates can be entered as two or four points.',
            style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 11, height: 1.35),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'device',
                icon: Icon(Icons.location_searching_rounded),
                label: Text('Use device location'),
              ),
              ButtonSegment(
                value: 'manual',
                icon: Icon(Icons.edit_location_alt_outlined),
                label: Text('Enter points'),
              ),
            ],
            selected: {_coordinateCaptureMethod},
            onSelectionChanged: (value) =>
                setState(() => _coordinateCaptureMethod = value.first),
          ),
          const SizedBox(height: 10),
          if (_coordinateCaptureMethod == 'device')
            _buildMapPicker(required)
          else
            _buildManualCoordinateFields(required),
        ],
      ),
    );
  }

  Widget _buildMapPicker(bool required) =>
      FormField<List<PropertyBoundaryPoint>>(
        initialValue: _boundaryPoints,
        validator: (_) => required && _boundaryPoints.length != 4
            ? 'Capture all four property corners with the device.'
            : null,
        builder: (state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openBoundaryPicker,
                icon: const Icon(Icons.location_searching_rounded),
                label: Text(_boundaryPoints.length == 4
                    ? 'Review 4 captured corners'
                    : 'Capture 4 corners with device'),
              ),
            ),
            if (_boundaryPoints.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${_boundaryPoints.length}/4 corners selected${_boundaryPoints.length == 4 ? ' - ${_landAreaController.text} sqm / ${_areaSqftController.text} sqft' : ''}',
                style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ],
            if (state.hasError) ...[
              const SizedBox(height: 6),
              Text(state.errorText!,
                  style: const TextStyle(
                      color: AppTheme.errorColor, fontSize: 11)),
            ],
          ],
        ),
      );

  Widget _buildManualCoordinateFields(bool required) => Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('How many points do you have?',
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              ),
              DropdownButton<int>(
                value: _manualPointCount,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 2, child: Text('2 points')),
                  DropdownMenuItem(value: 4, child: Text('4 points')),
                ],
                onChanged: (value) => setState(() {
                  _manualPointCount = value ?? 2;
                  _syncManualBoundary();
                }),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...List.generate(
            _manualPointCount,
            (index) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _manualLatControllers[index],
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      decoration: InputDecoration(
                          labelText: 'Point ${index + 1} latitude'),
                      onChanged: (_) => _syncManualBoundary(),
                      validator: required
                          ? (value) => double.tryParse(value ?? '') == null
                              ? 'Enter latitude'
                              : null
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _manualLngControllers[index],
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      decoration: InputDecoration(
                          labelText: 'Point ${index + 1} longitude'),
                      onChanged: (_) => _syncManualBoundary(),
                      validator: required
                          ? (value) => double.tryParse(value ?? '') == null
                              ? 'Enter longitude'
                              : null
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_manualPointCount == 2)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Two points are stored for verification, but an area cannot be calculated until all four corners are available.',
                style: TextStyle(
                    color: AppTheme.textSecondary, fontSize: 10, height: 1.3),
              ),
            ),
        ],
      );

  Future<void> _openBoundaryPicker() async {
    final points = await Navigator.push<List<PropertyBoundaryPoint>>(
      context,
      MaterialPageRoute(
        builder: (_) => const BoundaryCoordinatePickerScreen(),
      ),
    );
    if (points == null || !mounted) return;
    setState(() {
      _boundaryPoints = points;
      _coordinateCaptureMethod = 'device';
      _applyBoundaryArea();
    });
  }

  void _syncManualBoundary() {
    final points = <PropertyBoundaryPoint>[];
    for (var index = 0; index < _manualPointCount; index++) {
      final latitude = double.tryParse(_manualLatControllers[index].text);
      final longitude = double.tryParse(_manualLngControllers[index].text);
      if (latitude == null || longitude == null) return;
      points
          .add(PropertyBoundaryPoint(latitude: latitude, longitude: longitude));
    }
    setState(() {
      _boundaryPoints = points;
      _applyBoundaryArea();
    });
  }

  void _applyBoundaryArea() {
    _coordinatesController.text = _boundaryPoints
        .map((point) =>
            '${point.latitude.toStringAsFixed(6)},${point.longitude.toStringAsFixed(6)}')
        .join('; ');
    final sqm = BoundaryAreaCalculator.areaSqm(_boundaryPoints);
    final sqft = BoundaryAreaCalculator.areaSqft(_boundaryPoints);
    if (sqm != null && sqft != null) {
      _landAreaController.text = sqm.toStringAsFixed(2);
      _areaSqftController.text = sqft.toStringAsFixed(2);
    } else {
      _areaSqftController.clear();
    }
  }

  Widget _buildLgaDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedLga,
        decoration: const InputDecoration(labelText: 'Local Government Area *'),
        items: DocumentationServices.lagosLgas.map((lga) {
          return DropdownMenuItem(value: lga, child: Text(lga));
        }).toList(),
        onChanged: (value) =>
            setState(() => _selectedLga = value ?? _selectedLga),
      ),
    );
  }

  Widget _buildPropertyStatusDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedPropertyStatus,
        decoration: const InputDecoration(labelText: 'Property status *'),
        items: const [
          'Individual',
          'Company',
          'Family',
          'Community',
          'Government',
        ].map((status) {
          return DropdownMenuItem(value: status, child: Text(status));
        }).toList(),
        onChanged: (value) => setState(
            () => _selectedPropertyStatus = value ?? _selectedPropertyStatus),
      ),
    );
  }

  Widget _buildTariffApplicantDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedTariffApplicantType,
        decoration: const InputDecoration(
          labelText: 'OSSG tariff applicant category *',
          helperText: 'Required for the official documentation request rate.',
        ),
        items: const ['Individual', 'Corporate']
            .map((type) => DropdownMenuItem(value: type, child: Text(type)))
            .toList(),
        onChanged: (value) => setState(() => _selectedTariffApplicantType =
            value ?? _selectedTariffApplicantType),
      ),
    );
  }

  String get _estimateNote {
    if (_isLandInformationSearch) {
      return 'This estimate uses the official Land Information component from the supplied June 2026 OSSG tariff. Supporting documents can improve record matching but are optional at submission.';
    }
    if (_selectedService.id == 'acquisition' &&
        _selectedServiceType.contains('Deed of Assignment')) {
      return 'OSSG land information uses the supplied June 2026 tariff. The legal chain-of-title review is a professional estimate and may be adjusted only when the document history requires additional scope.';
    }
    if (_selectedService.id == 'acquisition' ||
        _selectedService.id == 'title-document' ||
        _selectedServiceType.contains('Chart Existing')) {
      return 'Land Information and Charting Information use the supplied June 2026 OSSG tariff without an added platform uplift.';
    }
    if (_selectedService.id == 'gazette') {
      return 'Gazette search and excision authority review are professional estimates. Plot-within-excision checks include charting where coordinates must be confirmed against the excised area.';
    }
    return 'Survey processing figures are an estimate. Official OSSG charting is applied when you choose Chart Existing Survey Plan.';
  }

  Widget _buildFeeRow(String label, int amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: isTotal ? AppTheme.textPrimary : AppTheme.textSecondary,
                fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
                fontSize: isTotal ? 14 : 12,
              ),
            ),
          ),
          Text(
            DocumentationServices.formatCurrency(amount),
            style: TextStyle(
              color: isTotal ? AppTheme.primaryColor : AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: isTotal ? 15 : 12,
            ),
          ),
        ],
      ),
    );
  }
}
