import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../utils/app_feedback.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  static const _brandPink = Color(0xFFD81B8A);

  final _formKey = GlobalKey<FormState>();

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _countryCtrl = TextEditingController(text: 'Nigeria');
  final _priceCtrl = TextEditingController();
  final _propertySizeCtrl = TextEditingController();
  final _areaSqftCtrl = TextEditingController();
  final _areaSqmCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _bedroomsCtrl = TextEditingController();
  final _bathroomsCtrl = TextEditingController();
  final _toiletsCtrl = TextEditingController();
  final _kitchenSizeCtrl = TextEditingController();
  final _parkingCtrl = TextEditingController();
  final _totalFloorsCtrl = TextEditingController();
  final _floorNumberCtrl = TextEditingController();
  final _officeRoomsCtrl = TextEditingController();
  final _conferenceRoomsCtrl = TextEditingController();
  final _storageSpaceCtrl = TextEditingController();
  final _monthlyRentCtrl = TextEditingController();
  final _securityDepositCtrl = TextEditingController();
  final _minimumRentalPeriodCtrl = TextEditingController();
  final _leaseAmountCtrl = TextEditingController();
  final _leaseDurationCtrl = TextEditingController();
  final _renewalTermsCtrl = TextEditingController();
  final _hourlyRateCtrl = TextEditingController();
  final _dailyRateCtrl = TextEditingController();
  final _weeklyRateCtrl = TextEditingController();
  final _checkInCtrl = TextEditingController();
  final _checkOutCtrl = TextEditingController();
  final _minimumStayCtrl = TextEditingController();
  final _maximumStayCtrl = TextEditingController();
  final _minimumBookingCtrl = TextEditingController();
  final _maximumBookingCtrl = TextEditingController();
  final _cancellationPolicyCtrl = TextEditingController();
  final _cautionFeeCtrl = TextEditingController();
  final _titleDocumentCtrl = TextEditingController();
  final _soilTypeCtrl = TextEditingController();
  final _contactNameCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _contactEmailCtrl = TextEditingController();
  final _contactWhatsappCtrl = TextEditingController();
  final _virtualTourCtrl = TextEditingController();
  final _videoCtrl = TextEditingController();
  final _amenityCtrl = TextEditingController();
  final _keywordCtrl = TextEditingController();
  final _applianceCtrl = TextEditingController();
  final _securityFeatureCtrl = TextEditingController();
  final _neighbourhoodFeatureCtrl = TextEditingController();
  final _accessibilityFeatureCtrl = TextEditingController();
  final _fireSafetyFeatureCtrl = TextEditingController();
  final _proximityCtrl = TextEditingController();
  final _serviceCtrl = TextEditingController();
  final _listerTermsCtrl = TextEditingController();
  final _clientClassCtrl = TextEditingController();
  final _clientCategoryCtrl = TextEditingController();
  final _clientEthnicityCtrl = TextEditingController();
  final _clientAgeRangeCtrl = TextEditingController();
  final _clientReligionCtrl = TextEditingController();
  final _minCoLiversCtrl = TextEditingController();
  final _maxCoLiversCtrl = TextEditingController();
  final _inspectionFeeCtrl = TextEditingController();
  final _inspectionPeriodCtrl = TextEditingController();
  final _inspectionDaysCtrl = TextEditingController();
  final _inspectionHoursCtrl = TextEditingController();

  String? _listingTypeId;
  String? _propertyTypeId;
  String? _categoryId;
  String _currency = 'NGN';
  String? _pricePeriod;
  String? _propertyCondition;
  String? _furnishingStatus;
  String? _propertyUsageType;
  String? _powerSupply;
  String? _landType;
  String? _topography;
  String? _fenceBoundaryStatus;
  String? _paymentFrequency;

  bool _diningRoom = false;
  bool _balconyTerrace = false;
  bool _petFriendly = false;
  bool _internetAvailable = false;
  bool _loadingDock = false;
  bool _waterAccess = false;
  bool _electricityAccess = false;
  bool _roadAccess = false;
  bool _allowCoLivingOffers = false;

  DateTime? _availableFrom;
  DateTime? _availableTo;

  final List<String> _amenities = [];
  final List<String> _keywords = [];
  final List<String> _appliances = [];
  final List<String> _securityFeatures = [];
  final List<String> _neighbourhoodFeatures = [];
  final List<String> _accessibilityFeatures = [];
  final List<String> _fireSafetyFeatures = [];
  final List<String> _proximityToAmenities = [];
  final List<String> _servicesIncluded = [];
  final List<XFile> _selectedImages = [];
  XFile? _selectedVideo;
  PlatformFile? _termsPdf;
  final _imagePicker = ImagePicker();

  List<Map<String, dynamic>> _listingTypes = [];
  List<Map<String, dynamic>> _propertyTypes = [];
  List<Map<String, dynamic>> _categories = [];
  bool _loading = false;
  bool _loadingData = true;
  bool _pickingTermsPdf = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    for (final ctrl in [
      _titleCtrl,
      _descCtrl,
      _locationCtrl,
      _cityCtrl,
      _stateCtrl,
      _countryCtrl,
      _priceCtrl,
      _propertySizeCtrl,
      _areaSqftCtrl,
      _areaSqmCtrl,
      _yearCtrl,
      _bedroomsCtrl,
      _bathroomsCtrl,
      _toiletsCtrl,
      _kitchenSizeCtrl,
      _parkingCtrl,
      _totalFloorsCtrl,
      _floorNumberCtrl,
      _officeRoomsCtrl,
      _conferenceRoomsCtrl,
      _storageSpaceCtrl,
      _monthlyRentCtrl,
      _securityDepositCtrl,
      _minimumRentalPeriodCtrl,
      _leaseAmountCtrl,
      _leaseDurationCtrl,
      _renewalTermsCtrl,
      _hourlyRateCtrl,
      _dailyRateCtrl,
      _weeklyRateCtrl,
      _checkInCtrl,
      _checkOutCtrl,
      _minimumStayCtrl,
      _maximumStayCtrl,
      _minimumBookingCtrl,
      _maximumBookingCtrl,
      _cancellationPolicyCtrl,
      _cautionFeeCtrl,
      _titleDocumentCtrl,
      _soilTypeCtrl,
      _contactNameCtrl,
      _contactPhoneCtrl,
      _contactEmailCtrl,
      _contactWhatsappCtrl,
      _virtualTourCtrl,
      _videoCtrl,
      _amenityCtrl,
      _keywordCtrl,
      _applianceCtrl,
      _securityFeatureCtrl,
      _neighbourhoodFeatureCtrl,
      _accessibilityFeatureCtrl,
      _fireSafetyFeatureCtrl,
      _proximityCtrl,
      _serviceCtrl,
      _listerTermsCtrl,
      _clientClassCtrl,
      _clientCategoryCtrl,
      _clientEthnicityCtrl,
      _clientAgeRangeCtrl,
      _clientReligionCtrl,
      _minCoLiversCtrl,
      _maxCoLiversCtrl,
      _inspectionFeeCtrl,
      _inspectionPeriodCtrl,
      _inspectionDaysCtrl,
      _inspectionHoursCtrl,
    ]) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final supabase = Supabase.instance.client;
      final results = await Future.wait([
        supabase.from('listing_types').select().order('name'),
        supabase.from('property_types').select().order('name'),
        supabase.from('categories').select().order('name'),
      ]);
      if (mounted) {
        setState(() {
          _listingTypes = List<Map<String, dynamic>>.from(results[0]);
          _propertyTypes = List<Map<String, dynamic>>.from(results[1]);
          _categories = List<Map<String, dynamic>>.from(results[2]);
          _loadingData = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingData = false);
        _showSnack('Could not load listing setup data: $e');
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_listingTypeId == null ||
        _propertyTypeId == null ||
        _categoryId == null) {
      _showSnack('Please select listing type, category and property type.');
      return;
    }

    setState(() => _loading = true);
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      final payload = <String, dynamic>{
        'title': _clean(_titleCtrl),
        'description': _clean(_descCtrl),
        'location': _clean(_locationCtrl),
        'city': _nullableText(_cityCtrl),
        'state': _nullableText(_stateCtrl),
        'country': _nullableText(_countryCtrl) ?? 'Nigeria',
        'listing_type_id': _listingTypeId,
        'property_type_id': _propertyTypeId,
        'category_id': _categoryId,
        'price': _decimal(_priceCtrl) ?? 0,
        'currency': _currency,
        'price_period': _pricePeriod,
        'property_condition': _propertyCondition,
        'property_size': _nullableText(_propertySizeCtrl),
        'area_sqft': _integer(_areaSqftCtrl),
        'area_sqm': _integer(_areaSqmCtrl),
        'year_of_construction': _integer(_yearCtrl),
        'bedrooms': _integer(_bedroomsCtrl),
        'bathrooms': _integer(_bathroomsCtrl),
        'toilets': _integer(_toiletsCtrl),
        'kitchen_size': _nullableText(_kitchenSizeCtrl),
        'dining_room': _diningRoom,
        'balcony_terrace': _balconyTerrace,
        'furnishing_status': _furnishingStatus,
        'parking_spaces': _integer(_parkingCtrl) ?? 0,
        'pet_friendly': _petFriendly,
        'appliances_included': _appliances,
        'security_features': _securityFeatures,
        'neighbourhood_features': _neighbourhoodFeatures,
        'property_usage_type': _propertyUsageType,
        'total_floors': _integer(_totalFloorsCtrl),
        'floor_number': _integer(_floorNumberCtrl),
        'office_rooms': _integer(_officeRoomsCtrl),
        'conference_rooms': _integer(_conferenceRoomsCtrl),
        'internet_available': _internetAvailable,
        'power_supply': _powerSupply,
        'loading_dock': _loadingDock,
        'storage_space': _nullableText(_storageSpaceCtrl),
        'accessibility_features': _accessibilityFeatures,
        'fire_safety_features': _fireSafetyFeatures,
        'land_type': _landType,
        'title_document': _nullableText(_titleDocumentCtrl),
        'topography': _topography,
        'water_access': _waterAccess,
        'electricity_access': _electricityAccess,
        'fence_boundary_status': _fenceBoundaryStatus,
        'road_access': _roadAccess,
        'soil_type': _nullableText(_soilTypeCtrl),
        'proximity_to_amenities': _proximityToAmenities,
        'monthly_rent_amount': _decimal(_monthlyRentCtrl),
        'security_deposit': null,
        'utilities_included': false,
        'payment_frequency': _paymentFrequency,
        'minimum_rental_period': _nullableText(_minimumRentalPeriodCtrl),
        'lease_amount': _decimal(_leaseAmountCtrl),
        'lease_duration': _nullableText(_leaseDurationCtrl),
        'renewal_terms': _nullableText(_renewalTermsCtrl),
        'hourly_rate': _decimal(_hourlyRateCtrl),
        'daily_rate': _decimal(_dailyRateCtrl),
        'weekly_rate': _decimal(_weeklyRateCtrl),
        'check_in_time': _nullableText(_checkInCtrl),
        'check_out_time': _nullableText(_checkOutCtrl),
        'minimum_stay_duration': _integer(_minimumStayCtrl),
        'maximum_stay_duration': _integer(_maximumStayCtrl),
        'minimum_booking_duration': _integer(_minimumBookingCtrl),
        'maximum_booking_duration': _integer(_maximumBookingCtrl),
        'cancellation_policy': _nullableText(_cancellationPolicyCtrl),
        'caution_fee': _decimal(_cautionFeeCtrl),
        'services_included': _servicesIncluded,
        'available_from': _dateOnly(_availableFrom),
        'available_to': _dateOnly(_availableTo),
        'amenities': _amenities,
        'keywords': _keywords,
        'contact_name': _nullableText(_contactNameCtrl),
        'contact_phone': _nullableText(_contactPhoneCtrl),
        'contact_email': _nullableText(_contactEmailCtrl),
        'contact_whatsapp': _nullableText(_contactWhatsappCtrl),
        'virtual_tour_url': null,
        'video_url': null,
        'has_virtual_tour': false,
        'lister_terms': _nullableText(_listerTermsCtrl),
        'lister_terms_pdf_url': null,
        'target_client_class': _nullableText(_clientClassCtrl),
        'target_client_category': _nullableText(_clientCategoryCtrl),
        'target_client_ethnicity': _nullableText(_clientEthnicityCtrl),
        'target_client_age_range': _nullableText(_clientAgeRangeCtrl),
        'target_client_religion': _nullableText(_clientReligionCtrl),
        'min_co_livers': _integer(_minCoLiversCtrl),
        'max_co_livers': _integer(_maxCoLiversCtrl),
        'allow_co_living_offers': _allowCoLivingOffers || _isSharedApartment,
        'inspection_fee': _decimal(_inspectionFeeCtrl),
        'inspection_period': _inspectionPeriodLabel,
        'user_id': userId,
        'is_active': true,
        'is_featured': false,
        'views_count': 0,
      };

      final listing = await _insertListingWithCompatibleSchema(payload);

      final listingId = listing['id'] as String;
      final mediaUpdate = <String, dynamic>{};
      if (_selectedImages.isNotEmpty) {
        final imageUrls = await _uploadListingImages(
          listingId: listingId,
          userId: userId,
        );
        if (imageUrls.isNotEmpty) {
          await _insertMarketplaceImages(listingId, imageUrls);
        }
      }
      if (_selectedVideo != null) {
        mediaUpdate['video_url'] = await _uploadListingFile(
          bytes: await _selectedVideo!.readAsBytes(),
          fileName: _selectedVideo!.name,
          listingId: listingId,
          userId: userId,
          folder: 'videos',
        );
      }
      if (_termsPdf != null) {
        mediaUpdate['lister_terms_pdf_url'] = await _uploadListingFile(
          bytes: await _termsPdfBytes(),
          fileName: _termsPdf!.name,
          listingId: listingId,
          userId: userId,
          folder: 'terms',
        );
      }
      if (mediaUpdate.isNotEmpty) {
        await _updateListingWithCompatibleSchema(listingId, mediaUpdate);
      }

      if (mounted) {
        _showSnack('Listing created successfully.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) _showSnack('Failed to create listing: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Create Listing')),
      body: _loadingData
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _header(),
                  _section(
                    title: 'Listing Identity',
                    icon: Icons.tune_rounded,
                    children: [
                      _dropdown(
                        'Listing Type',
                        _listingTypes,
                        _listingTypeId,
                        (v) => setState(() => _listingTypeId = v),
                        required: true,
                      ),
                      _dropdown(
                        'Category',
                        _categories,
                        _categoryId,
                        (v) => setState(() {
                          _categoryId = v;
                          _propertyTypeId = null;
                        }),
                        required: true,
                      ),
                      _dropdown(
                        'Property Type',
                        _filteredPropertyTypes,
                        _propertyTypeId,
                        (v) => setState(() {
                          _propertyTypeId = v;
                          if (_isSharedApartment) _allowCoLivingOffers = true;
                        }),
                        required: true,
                      ),
                    ],
                  ),
                  _section(
                    title: 'Core Details',
                    icon: Icons.edit_note_rounded,
                    children: [
                      _field(_titleCtrl, 'Listing Title', Icons.title,
                          required: true),
                      _field(
                        _descCtrl,
                        'Description',
                        Icons.description_outlined,
                        required: true,
                        maxLines: 4,
                      ),
                      _field(_locationCtrl, 'Street / Area Location',
                          Icons.location_on_outlined,
                          required: true),
                      Row(
                        children: [
                          Expanded(
                            child: _field(_cityCtrl, 'City',
                                Icons.location_city_outlined),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child:
                                _field(_stateCtrl, 'State', Icons.map_outlined),
                          ),
                        ],
                      ),
                      _field(_countryCtrl, 'Country', Icons.public_outlined),
                    ],
                  ),
                  _section(
                    title: 'Pricing and Availability',
                    icon: Icons.payments_outlined,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _field(
                              _priceCtrl,
                              'Primary Price',
                              Icons.sell_outlined,
                              required: true,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _simpleDropdown(
                              'Currency',
                              _currency,
                              ['NGN', 'USD', 'EUR', 'GBP'],
                              (v) => setState(() => _currency = v ?? 'NGN'),
                            ),
                          ),
                        ],
                      ),
                      _simpleDropdown(
                        'Price Period',
                        _pricePeriod,
                        ['one-time', 'month', 'year', 'day', 'week', 'hour'],
                        _setPricePeriod,
                        clearable: true,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _dateTile(
                              'Available From',
                              _availableFrom,
                              (date) => setState(() => _availableFrom = date),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _dateTile(
                              'Available To',
                              _availableTo,
                              (date) => setState(() => _availableTo = date),
                              accent: true,
                            ),
                          ),
                        ],
                      ),
                      if (_availableTo != null)
                        _note(
                          'Listings with Available To set will show the live marketplace countdown until that date ends.',
                        ),
                    ],
                  ),
                  if (_isRent) _rentSection(),
                  if (_isRent) _coLivingPreferenceSection(),
                  if (_isLease) _leaseSection(),
                  if (_isBooking) _bookingSection(),
                  _propertySpecificationsSection(),
                  if (_isResidential) _residentialSection(),
                  if (_isCommercial || _isIndustrial) _commercialSection(),
                  if (_isLand) _landSection(),
                  _featuresSection(),
                  _imageUploadSection(),
                  _termsAndInspectionSection(),
                  _section(
                    title: 'Contact and Media',
                    icon: Icons.perm_phone_msg_outlined,
                    children: [
                      _field(_contactNameCtrl, 'Contact Name',
                          Icons.person_outline),
                      _field(_contactPhoneCtrl, 'Contact Phone',
                          Icons.phone_outlined,
                          keyboardType: TextInputType.phone),
                      _field(_contactWhatsappCtrl, 'WhatsApp Number',
                          Icons.chat_outlined,
                          keyboardType: TextInputType.phone),
                      _field(_contactEmailCtrl, 'Contact Email',
                          Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress),
                      _videoUploadTile(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Create Listing'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _header() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, _brandPink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Professional Marketplace Listing',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Complete the fields that match this asset so buyers and renters can evaluate it quickly.',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _rentSection() => _section(
        title: 'Rental Terms',
        icon: Icons.apartment_rounded,
        children: [
          _field(_monthlyRentCtrl, 'Monthly Rent Amount', Icons.payments,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true)),
          _simpleDropdown(
            'Payment Frequency',
            _paymentFrequency,
            ['monthly', 'quarterly', 'biannual', 'yearly'],
            (v) => setState(() => _paymentFrequency = v),
            clearable: true,
          ),
          _field(_minimumRentalPeriodCtrl, 'Minimum Rental Period',
              Icons.timelapse_outlined),
        ],
      );

  Widget _coLivingPreferenceSection() => _section(
        title: 'Co-Living Occupant Preferences',
        icon: Icons.diversity_3_outlined,
        children: [
          _switchRow(
            _isSharedApartment
                ? 'List as shared-apartment co-living'
                : 'Accept co-living occupant offers',
            _allowCoLivingOffers || _isSharedApartment,
            _isSharedApartment
                ? (_) {}
                : (v) => setState(() => _allowCoLivingOffers = v),
          ),
          Row(
            children: [
              Expanded(
                child: _controllerDropdown(
                  'Min occupants',
                  _minCoLiversCtrl,
                  List.generate(10, (i) => '${i + 1}'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _controllerDropdown(
                  'Max occupants',
                  _maxCoLiversCtrl,
                  List.generate(12, (i) => '${i + 1}'),
                ),
              ),
            ],
          ),
          _controllerDropdown(
            'Client Class',
            _clientClassCtrl,
            const [
              'Students',
              'Professionals',
              'Entrepreneurs',
              'NYSC Members',
              'Remote Workers',
              'Any',
            ],
          ),
          _controllerDropdown(
            'Client Category',
            _clientCategoryCtrl,
            const ['Male', 'Female', 'Mixed', 'Couple', 'Family', 'Any'],
          ),
          Row(
            children: [
              Expanded(
                child: _controllerDropdown(
                  'Age Range',
                  _clientAgeRangeCtrl,
                  const ['18-24', '25-34', '35-44', '45+', 'Any'],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _controllerDropdown(
                  'Religion',
                  _clientReligionCtrl,
                  const ['Christian', 'Muslim', 'Traditional', 'Any'],
                ),
              ),
            ],
          ),
          _controllerDropdown(
            'Ethnicity Preference',
            _clientEthnicityCtrl,
            const ['Yoruba', 'Igbo', 'Hausa', 'Other', 'Any'],
          ),
          _note(
            'These preferences help interested occupants filter their interest before joining a co-living request.',
          ),
        ],
      );

  Widget _leaseSection() => _section(
        title: 'Lease Terms',
        icon: Icons.real_estate_agent_outlined,
        children: [
          _field(_leaseAmountCtrl, 'Lease Amount', Icons.payments,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true)),
          _field(_leaseDurationCtrl, 'Lease Duration',
              Icons.calendar_view_month_outlined),
          _field(_renewalTermsCtrl, 'Renewal Terms', Icons.assignment_add),
        ],
      );

  Widget _propertySpecificationsSection() {
    final children = <Widget>[
      _simpleDropdown(
        'Condition',
        _propertyCondition,
        ['new', 'excellent', 'good', 'fair', 'needs_renovation'],
        (v) => setState(() => _propertyCondition = v),
        clearable: true,
      ),
      if (_needsYearBuilt)
        _field(
          _yearCtrl,
          'Year Built',
          Icons.calendar_month_outlined,
          keyboardType: TextInputType.number,
        ),
      if (_needsSizeDescription)
        _field(_propertySizeCtrl, 'Size Description', Icons.straighten),
      if (_needsArea) ...[
        Row(
          children: [
            Expanded(
              child: _field(
                  _areaSqftCtrl, 'Area Sqft', Icons.square_foot_outlined,
                  keyboardType: TextInputType.number),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                  _areaSqmCtrl, 'Area Sqm', Icons.aspect_ratio_outlined,
                  keyboardType: TextInputType.number),
            ),
          ],
        ),
      ],
      if (_needsFloorDetails)
        Row(
          children: [
            Expanded(
              child: _field(
                  _totalFloorsCtrl, 'Total Floors', Icons.layers_outlined,
                  keyboardType: TextInputType.number),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                  _floorNumberCtrl, 'Floor Number', Icons.stairs_outlined,
                  keyboardType: TextInputType.number),
            ),
          ],
        ),
    ];

    return _section(
      title: 'Property Specifications',
      icon: Icons.foundation_outlined,
      children: children,
    );
  }

  Widget _bookingSection() => _section(
        title: 'Booking Configuration',
        icon: Icons.event_available_outlined,
        children: [
          Row(
            children: [
              Expanded(
                child: _field(
                    _hourlyRateCtrl, 'Hourly Rate', Icons.schedule_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                    _dailyRateCtrl, 'Daily Rate', Icons.today_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true)),
              ),
            ],
          ),
          _field(_weeklyRateCtrl, 'Weekly Rate', Icons.date_range_outlined,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true)),
          Row(
            children: [
              Expanded(
                child: _field(
                    _checkInCtrl, 'Check-in Time', Icons.login_outlined,
                    hint: '14:00'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                    _checkOutCtrl, 'Check-out Time', Icons.logout_outlined,
                    hint: '11:00'),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _field(_minimumStayCtrl, 'Min Stay Days',
                    Icons.keyboard_arrow_down,
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                    _maximumStayCtrl, 'Max Stay Days', Icons.keyboard_arrow_up,
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _field(_minimumBookingCtrl, 'Min Booking Hours',
                    Icons.timer_outlined,
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                    _maximumBookingCtrl, 'Max Booking Hours', Icons.more_time,
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
          _field(_cancellationPolicyCtrl, 'Cancellation Policy',
              Icons.policy_outlined,
              maxLines: 3),
          _field(_cautionFeeCtrl, 'Caution Fee', Icons.savings_outlined,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true)),
          _chipEditor(
            label: 'Services Included',
            controller: _serviceCtrl,
            values: _servicesIncluded,
          ),
        ],
      );

  Widget _residentialSection() => _section(
        title: 'Residential Living Details',
        icon: Icons.bedroom_parent_outlined,
        children: [
          Row(
            children: [
              Expanded(
                child: _field(_bedroomsCtrl, 'Bedrooms', Icons.bed_outlined,
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                    _bathroomsCtrl, 'Bathrooms', Icons.bathtub_outlined,
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _field(_toiletsCtrl, 'Toilets', Icons.wc_outlined,
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                    _kitchenSizeCtrl, 'Kitchen Size', Icons.kitchen_outlined),
              ),
            ],
          ),
          _simpleDropdown(
            'Furnishing Status',
            _furnishingStatus,
            ['furnished', 'semi-furnished', 'unfurnished'],
            (v) => setState(() => _furnishingStatus = v),
            clearable: true,
          ),
          _field(_parkingCtrl, 'Parking Spaces', Icons.local_parking_outlined,
              keyboardType: TextInputType.number),
          _switchRow('Dining Room', _diningRoom,
              (v) => setState(() => _diningRoom = v)),
          _switchRow('Balcony / Terrace', _balconyTerrace,
              (v) => setState(() => _balconyTerrace = v)),
          _switchRow('Pet Friendly', _petFriendly,
              (v) => setState(() => _petFriendly = v)),
          _chipEditor(
            label: 'Appliances Included',
            controller: _applianceCtrl,
            values: _appliances,
          ),
        ],
      );

  Widget _commercialSection() => _section(
        title: _isIndustrial
            ? 'Industrial Facility Details'
            : 'Commercial Details',
        icon: Icons.business_center_outlined,
        children: [
          Row(
            children: [
              Expanded(
                child: _field(_officeRoomsCtrl, 'Office Rooms',
                    Icons.meeting_room_outlined,
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(_conferenceRoomsCtrl, 'Conference Rooms',
                    Icons.groups_outlined,
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
          _simpleDropdown(
            'Power Supply',
            _powerSupply,
            ['24/7', 'stable', 'generator_backup', 'limited', 'none'],
            (v) => setState(() => _powerSupply = v),
            clearable: true,
          ),
          _field(
              _storageSpaceCtrl, 'Storage Space', Icons.inventory_2_outlined),
          _switchRow('Internet Available', _internetAvailable,
              (v) => setState(() => _internetAvailable = v)),
          _switchRow('Loading Dock', _loadingDock,
              (v) => setState(() => _loadingDock = v)),
          _chipEditor(
            label: 'Accessibility Features',
            controller: _accessibilityFeatureCtrl,
            values: _accessibilityFeatures,
          ),
          _chipEditor(
            label: 'Fire Safety Features',
            controller: _fireSafetyFeatureCtrl,
            values: _fireSafetyFeatures,
          ),
        ],
      );

  Widget _landSection() => _section(
        title: 'Land and Documentation',
        icon: Icons.terrain_outlined,
        children: [
          _simpleDropdown(
            'Land Type',
            _landType,
            [
              'residential',
              'commercial',
              'agricultural',
              'industrial',
              'mixed_use',
              'waterfront'
            ],
            (v) => setState(() => _landType = v),
            clearable: true,
          ),
          _field(
              _titleDocumentCtrl, 'Title Document', Icons.description_outlined,
              hint: 'C of O, Governor Consent, Deed, Gazette'),
          _simpleDropdown(
            'Topography',
            _topography,
            ['flat', 'sloped', 'dry', 'swampy', 'rocky', 'mixed'],
            (v) => setState(() => _topography = v),
            clearable: true,
          ),
          _simpleDropdown(
            'Fence / Boundary Status',
            _fenceBoundaryStatus,
            ['fenced', 'partly_fenced', 'surveyed', 'unmarked'],
            (v) => setState(() => _fenceBoundaryStatus = v),
            clearable: true,
          ),
          _field(_soilTypeCtrl, 'Soil Type', Icons.grass_outlined),
          _switchRow('Water Access', _waterAccess,
              (v) => setState(() => _waterAccess = v)),
          _switchRow('Electricity Access', _electricityAccess,
              (v) => setState(() => _electricityAccess = v)),
          _switchRow('Road Access', _roadAccess,
              (v) => setState(() => _roadAccess = v)),
          _chipEditor(
            label: 'Proximity to Amenities',
            controller: _proximityCtrl,
            values: _proximityToAmenities,
          ),
        ],
      );

  Widget _featuresSection() => _section(
        title: 'Features and Search Signals',
        icon: Icons.auto_awesome_outlined,
        children: [
          _chipEditor(
            label: 'Amenities',
            controller: _amenityCtrl,
            values: _amenities,
          ),
          _chipEditor(
            label: 'Security Features',
            controller: _securityFeatureCtrl,
            values: _securityFeatures,
          ),
          _chipEditor(
            label: 'Neighbourhood Features',
            controller: _neighbourhoodFeatureCtrl,
            values: _neighbourhoodFeatures,
          ),
          _chipEditor(
            label: 'Keywords',
            controller: _keywordCtrl,
            values: _keywords,
          ),
        ],
      );

  Widget _termsAndInspectionSection() => _section(
        title: 'Lister Terms and Inspection',
        icon: Icons.rule_folder_outlined,
        children: [
          _pdfUploadTile(),
          Row(
            children: [
              Expanded(
                child: _field(_inspectionFeeCtrl, 'Inspection Fee',
                    Icons.payments_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true)),
              ),
              const SizedBox(width: 10),
              Expanded(child: _inspectionPeriodPicker()),
            ],
          ),
        ],
      );

  Widget _pdfUploadTile() => SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _pickingTermsPdf ? null : _pickTermsPdf,
          icon: _pickingTermsPdf
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.picture_as_pdf_outlined),
          label: Text(
            _pickingTermsPdf
                ? 'Opening files...'
                : _termsPdf == null
                    ? 'Upload lister T&Cs (PDF only)'
                    : _termsPdf!.name,
            overflow: TextOverflow.ellipsis,
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: _brandPink,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
            side: BorderSide(color: _brandPink.withValues(alpha: 0.35)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );

  Widget _inspectionPeriodPicker() => InkWell(
        onTap: _chooseInspectionPeriod,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Inspection Period',
            prefixIcon: Icon(Icons.schedule_outlined),
          ),
          child: Text(
            _inspectionPeriodLabel ?? 'Choose days and hours',
            style: const TextStyle(fontSize: 13),
          ),
        ),
      );

  Widget _videoUploadTile() => InkWell(
        onTap: _pickVideo,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Listing Video',
            prefixIcon: Icon(Icons.video_library_outlined),
          ),
          child: Text(
            _selectedVideo == null ? 'Upload video' : _selectedVideo!.name,
            style: const TextStyle(fontSize: 13),
          ),
        ),
      );

  Widget _imageUploadSection() => _section(
        title: 'Listing Images',
        icon: Icons.photo_library_outlined,
        children: [
          InkWell(
            onTap: _pickImages,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor.withValues(alpha: 0.08),
                    _brandPink.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_outlined,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload marketplace photos',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'The first image becomes the primary listing image.',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: AppTheme.textSecondary),
                ],
              ),
            ),
          ),
          if (_selectedImages.isNotEmpty)
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _selectedImages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final image = _selectedImages[index];
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: FutureBuilder<Uint8List>(
                          future: image.readAsBytes(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const SizedBox(
                                width: 92,
                                height: 92,
                                child: ColoredBox(color: Color(0xFFF1F2F7)),
                              );
                            }
                            return Image.memory(
                              snapshot.data!,
                              width: 92,
                              height: 92,
                              fit: BoxFit.cover,
                            );
                          },
                        ),
                      ),
                      Positioned(
                        left: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: index == 0
                                ? _brandPink
                                : Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            index == 0 ? 'Primary' : '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: InkWell(
                          onTap: () => setState(
                            () => _selectedImages.removeAt(index),
                          ),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.62),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      );

  Widget _section({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.12),
                      _brandPink.withValues(alpha: 0.14),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppTheme.primaryColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children.expand((child) => [child, const SizedBox(height: 12)]),
        ]..removeLast(),
      ),
    );
  }

  Future<void> _pickImages() async {
    final images = await _imagePicker.pickMultiImage(imageQuality: 86);
    if (images.isEmpty) return;
    setState(() {
      _selectedImages
        ..clear()
        ..addAll(images);
    });
  }

  Future<List<String>> _uploadListingImages({
    required String listingId,
    required String userId,
  }) async {
    final storage = Supabase.instance.client.storage.from('property-images');
    final urls = <String>[];

    for (var i = 0; i < _selectedImages.length; i++) {
      final image = _selectedImages[i];
      final bytes = await image.readAsBytes();
      final extension = _extensionFor(image.name);
      final path =
          'marketplace/$userId/$listingId/${DateTime.now().millisecondsSinceEpoch}_$i.$extension';

      await storage.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(
          contentType: _contentTypeFor(extension),
          upsert: true,
        ),
      );
      urls.add(storage.getPublicUrl(path));
    }

    return urls;
  }

  Future<String> _uploadListingFile({
    required Uint8List bytes,
    required String fileName,
    required String listingId,
    required String userId,
    required String folder,
  }) async {
    final storage = Supabase.instance.client.storage.from('property-images');
    final extension = _extensionFor(fileName);
    final path =
        'marketplace/$userId/$listingId/$folder/${DateTime.now().millisecondsSinceEpoch}.$extension';

    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: _contentTypeFor(extension),
        upsert: true,
      ),
    );
    return storage.getPublicUrl(path);
  }

  Future<Uint8List> _termsPdfBytes() async {
    final bytes = _termsPdf?.bytes;
    if (bytes != null) return bytes;

    final path = _termsPdf?.path;
    if (path == null) {
      throw Exception(
          'The selected PDF could not be read. Please choose it again.');
    }
    return XFile(path).readAsBytes();
  }

  Future<Map<String, dynamic>> _insertListingWithCompatibleSchema(
    Map<String, dynamic> payload,
  ) async {
    final compatiblePayload = Map<String, dynamic>.from(payload);
    for (var attempt = 0; attempt < 16; attempt++) {
      try {
        final result = await Supabase.instance.client
            .from('marketplace_listings')
            .insert(compatiblePayload)
            .select('id')
            .single();
        return Map<String, dynamic>.from(result);
      } catch (error) {
        final unavailableColumn = _unavailableColumn(error);
        if (unavailableColumn == null ||
            !compatiblePayload.containsKey(unavailableColumn)) {
          rethrow;
        }
        compatiblePayload.remove(unavailableColumn);
      }
    }
    throw Exception(
        'Could not create listing with the current database schema.');
  }

  Future<void> _updateListingWithCompatibleSchema(
    String listingId,
    Map<String, dynamic> payload,
  ) async {
    final compatiblePayload = Map<String, dynamic>.from(payload);
    while (compatiblePayload.isNotEmpty) {
      try {
        await Supabase.instance.client
            .from('marketplace_listings')
            .update(compatiblePayload)
            .eq('id', listingId);
        return;
      } catch (error) {
        final unavailableColumn = _unavailableColumn(error);
        if (unavailableColumn == null ||
            !compatiblePayload.containsKey(unavailableColumn)) {
          rethrow;
        }
        compatiblePayload.remove(unavailableColumn);
      }
    }
  }

  String? _unavailableColumn(Object error) {
    final message = error.toString();
    if (!message.contains('Could not find the')) return null;
    final match = RegExp("'([^']+)' column").firstMatch(message);
    return match?.group(1);
  }

  Future<void> _insertMarketplaceImages(
    String listingId,
    List<String> imageUrls,
  ) async {
    final rows = imageUrls.asMap().entries.map((entry) {
      return {
        'marketplace_listing_id': listingId,
        'image_url': entry.value,
        'is_primary': entry.key == 0,
        'display_order': entry.key,
      };
    }).toList();

    await Supabase.instance.client.from('marketplace_images').insert(rows);
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool required = false,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? hint,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines > 1,
      ),
      validator: required
          ? (v) => v == null || v.trim().isEmpty ? 'Required' : null
          : null,
    );
  }

  Widget _dropdown(
    String label,
    List<Map<String, dynamic>> items,
    String? value,
    ValueChanged<String?> onChanged, {
    bool required = false,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: items
          .map(
            (item) => DropdownMenuItem(
              value: item['id'] as String,
              child: Text(item['name']?.toString() ?? 'Unnamed'),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: required ? (v) => v == null ? 'Required' : null : null,
    );
  }

  Widget _simpleDropdown(
    String label,
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged, {
    bool clearable = false,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        if (clearable)
          const DropdownMenuItem(value: '', child: Text('Not specified')),
        ...items.map(
          (item) => DropdownMenuItem(value: item, child: Text(_humanize(item))),
        ),
      ],
      onChanged: (v) => onChanged(v == '' ? null : v),
    );
  }

  Widget _controllerDropdown(
    String label,
    TextEditingController controller,
    List<String> items,
  ) {
    final current = controller.text.trim().isEmpty ? null : controller.text;
    return DropdownButtonFormField<String>(
      initialValue: items.contains(current) ? current : null,
      decoration: InputDecoration(labelText: label),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: (value) => setState(() => controller.text = value ?? ''),
    );
  }

  Future<void> _setPricePeriod(String? value) async {
    setState(() => _pricePeriod = value);
    if (value == null ||
        !_isRent ||
        _isSharedApartment ||
        _allowCoLivingOffers) {
      return;
    }

    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Allow co-living offers?'),
        content: const Text(
          'This rental listing may also interest co-living occupants who want to share an apartment. Do you agree to receive offers from this kind of client?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No, marketplace only'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _brandPink),
            child: const Text('Yes, allow'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    setState(() => _allowCoLivingOffers = agreed == true);
  }

  Future<void> _pickTermsPdf() async {
    if (_pickingTermsPdf) return;
    setState(() => _pickingTermsPdf = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      if ((file.extension ?? '').toLowerCase() != 'pdf') {
        _showSnack('Only PDF files are allowed for lister T&Cs.');
        return;
      }
      if (file.bytes == null && file.path == null) {
        _showSnack(
            'The selected PDF could not be read. Please choose it again.');
        return;
      }
      setState(() => _termsPdf = file);
    } catch (error) {
      _showSnack('Could not open files: $error');
    } finally {
      if (mounted) setState(() => _pickingTermsPdf = false);
    }
  }

  Future<void> _pickVideo() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video == null) return;
    setState(() => _selectedVideo = video);
  }

  Future<void> _chooseInspectionPeriod() async {
    final selectedDays = <String>{
      ..._inspectionDaysCtrl.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty),
    };
    final hourParts = _inspectionHoursCtrl.text.split('-');
    var startHour = hourParts.isNotEmpty && hourParts.first.trim().isNotEmpty
        ? hourParts.first.trim()
        : '09:00';
    var endHour = hourParts.length > 1 && hourParts[1].trim().isNotEmpty
        ? hourParts[1].trim()
        : '17:00';

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          const days = [
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday',
            'Sunday',
          ];
          const hours = [
            '07:00',
            '08:00',
            '09:00',
            '10:00',
            '11:00',
            '12:00',
            '13:00',
            '14:00',
            '15:00',
            '16:00',
            '17:00',
            '18:00',
            '19:00',
          ];
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose inspection days and hours',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: days.map((day) {
                    final selected = selectedDays.contains(day);
                    return FilterChip(
                      label: Text(day),
                      selected: selected,
                      selectedColor: _brandPink.withValues(alpha: 0.18),
                      onSelected: (value) => setSheetState(() {
                        value
                            ? selectedDays.add(day)
                            : selectedDays.remove(day);
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            hours.contains(startHour) ? startHour : '09:00',
                        decoration: const InputDecoration(labelText: 'From'),
                        items: hours
                            .map((hour) => DropdownMenuItem(
                                value: hour, child: Text(hour)))
                            .toList(),
                        onChanged: (value) =>
                            setSheetState(() => startHour = value ?? startHour),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            hours.contains(endHour) ? endHour : '17:00',
                        decoration: const InputDecoration(labelText: 'To'),
                        items: hours
                            .map((hour) => DropdownMenuItem(
                                value: hour, child: Text(hour)))
                            .toList(),
                        onChanged: (value) =>
                            setSheetState(() => endHour = value ?? endHour),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, {
                      'days': selectedDays.join(', '),
                      'hours': '$startHour-$endHour',
                    }),
                    style:
                        ElevatedButton.styleFrom(backgroundColor: _brandPink),
                    child: const Text('Apply Period'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (result == null) return;
    setState(() {
      _inspectionDaysCtrl.text = result['days'] ?? '';
      _inspectionHoursCtrl.text = result['hours'] ?? '';
      _inspectionPeriodCtrl.text = _inspectionPeriodLabel ?? '';
    });
  }

  String? get _inspectionPeriodLabel {
    final days = _inspectionDaysCtrl.text.trim();
    final hours = _inspectionHoursCtrl.text.trim();
    if (days.isEmpty && hours.isEmpty) return null;
    if (days.isEmpty) return hours;
    if (hours.isEmpty) return days;
    return '$days • $hours';
  }

  Widget _dateTile(
    String label,
    DateTime? value,
    ValueChanged<DateTime?> onChanged, {
    bool accent = false,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        onChanged(picked);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: AppTheme.borderColor),
          borderRadius: BorderRadius.circular(12),
          color: accent ? _brandPink.withValues(alpha: 0.04) : Colors.white,
        ),
        child: Row(
          children: [
            Icon(
              accent ? Icons.hourglass_bottom_rounded : Icons.event_outlined,
              color: accent ? _brandPink : AppTheme.primaryColor,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 10, color: AppTheme.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    value == null ? 'Select date' : _formatDate(value),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (value != null)
              IconButton(
                onPressed: () => onChanged(null),
                icon: const Icon(Icons.close, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: _brandPink,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _chipEditor({
    required String label,
    required TextEditingController controller,
    required List<String> values,
  }) {
    void addValue() {
      final value = controller.text.trim();
      if (value.isEmpty || values.contains(value)) return;
      setState(() {
        values.add(value);
        controller.clear();
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: label,
                  prefixIcon: const Icon(Icons.add_circle_outline),
                ),
                onFieldSubmitted: (_) => addValue(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: addValue,
              icon: const Icon(Icons.add),
              style:
                  IconButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            ),
          ],
        ),
        if (values.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: values
                .map(
                  (value) => InputChip(
                    label: Text(value),
                    selectedColor: _brandPink.withValues(alpha: 0.16),
                    onDeleted: () => setState(() => values.remove(value)),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _note(String text) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _brandPink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredPropertyTypes {
    if (_categoryId == null) return _propertyTypes;
    final filtered = _propertyTypes
        .where((item) => item['category_id']?.toString() == _categoryId)
        .toList();
    return filtered.isEmpty ? _propertyTypes : filtered;
  }

  String get _selectedCategoryName =>
      _nameFor(_categories, _categoryId).toLowerCase();

  String get _selectedListingTypeName =>
      _nameFor(_listingTypes, _listingTypeId).toLowerCase();
  String get _selectedPropertyTypeName =>
      _nameFor(_propertyTypes, _propertyTypeId).toLowerCase();

  bool get _isResidential => _selectedCategoryName.contains('residential');
  bool get _isCommercial => _selectedCategoryName.contains('commercial');
  bool get _isIndustrial => _selectedCategoryName.contains('industrial');
  bool get _isLand => _selectedCategoryName.contains('land');
  bool get _isRent => _selectedListingTypeName.contains('rent');
  bool get _isLease => _selectedListingTypeName.contains('lease');
  bool get _isBooking => _selectedListingTypeName.contains('booking');
  bool get _isSharedApartment =>
      _selectedPropertyTypeName.contains('shared') &&
      _selectedPropertyTypeName.contains('apartment');
  bool get _isHouseLike =>
      _selectedPropertyTypeName.contains('house') ||
      _selectedPropertyTypeName.contains('duplex') ||
      _selectedPropertyTypeName.contains('terrace') ||
      _selectedPropertyTypeName.contains('maisonette') ||
      _selectedPropertyTypeName.contains('bungalow');
  bool get _isFlatLike =>
      _selectedPropertyTypeName.contains('flat') ||
      _selectedPropertyTypeName.contains('apartment') ||
      _selectedPropertyTypeName.contains('serviced');
  bool get _isFacilityLike =>
      _selectedPropertyTypeName.contains('office') ||
      _selectedPropertyTypeName.contains('warehouse') ||
      _selectedPropertyTypeName.contains('factory') ||
      _selectedPropertyTypeName.contains('shop') ||
      _selectedPropertyTypeName.contains('facility');
  bool get _needsYearBuilt => !_isLand;
  bool get _needsSizeDescription => _isLand || _isFacilityLike;
  bool get _needsArea => _isLand || _isCommercial || _isIndustrial;
  bool get _needsFloorDetails =>
      !_isLand && !_isHouseLike && (_isFlatLike || _isFacilityLike);

  String _nameFor(List<Map<String, dynamic>> items, String? id) {
    if (id == null) return '';
    for (final item in items) {
      if (item['id']?.toString() == id) return item['name']?.toString() ?? '';
    }
    return '';
  }

  String _clean(TextEditingController ctrl) => ctrl.text.trim();

  String? _nullableText(TextEditingController ctrl) {
    final text = ctrl.text.trim();
    return text.isEmpty ? null : text;
  }

  int? _integer(TextEditingController ctrl) {
    final text = ctrl.text.trim();
    return text.isEmpty ? null : int.tryParse(text);
  }

  double? _decimal(TextEditingController ctrl) {
    final text = ctrl.text.trim().replaceAll(',', '');
    return text.isEmpty ? null : double.tryParse(text);
  }

  String _extensionFor(String fileName) {
    final parts = fileName.split('.');
    if (parts.length < 2) return 'jpg';
    final ext = parts.last.toLowerCase();
    return ext == 'jpeg' ? 'jpg' : ext;
  }

  String _contentTypeFor(String extension) {
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'pdf' => 'application/pdf',
      'mp4' => 'video/mp4',
      'mov' => 'video/quicktime',
      'webm' => 'video/webm',
      _ => 'image/jpeg',
    };
  }

  String? _dateOnly(DateTime? date) {
    if (date == null) return null;
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) => _dateOnly(date) ?? '';

  String _humanize(String value) {
    return value
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }

  void _showSnack(String message) {
    final lower = message.toLowerCase();
    final isError = lower.contains('failed') ||
        lower.contains('could not') ||
        lower.contains('required') ||
        lower.contains('allowed') ||
        lower.contains('select');
    AppFeedback.show(
      context,
      message,
      type: isError ? AppFeedbackType.error : AppFeedbackType.success,
    );
  }
}
