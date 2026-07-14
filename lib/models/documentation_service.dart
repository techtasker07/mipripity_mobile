import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../config/theme.dart';

enum DocumentationServiceStatus { available, comingSoon }

class DocumentationProcessStep {
  final int step;
  final String title;
  final String description;
  final String duration;

  const DocumentationProcessStep({
    required this.step,
    required this.title,
    required this.description,
    required this.duration,
  });
}

class DocumentationService {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final DocumentationServiceStatus status;
  final List<String> features;
  final List<DocumentationProcessStep> processSteps;
  final List<String> requirements;
  final List<String> benefits;
  final String processingTime;
  final List<String> serviceTypes;

  const DocumentationService({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.status,
    required this.features,
    required this.processSteps,
    required this.requirements,
    required this.benefits,
    required this.processingTime,
    required this.serviceTypes,
  });

  bool get isAvailable => status == DocumentationServiceStatus.available;
}

class DocumentationFeeEstimate {
  final List<MapEntry<String, int>> items;
  final int subtotal;
  final int tax;
  final int total;

  const DocumentationFeeEstimate({
    required this.items,
    required this.subtotal,
    required this.tax,
    required this.total,
  });
}

class DocumentationServices {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_NG',
    symbol: 'NGN ',
    decimalDigits: 0,
  );

  static const List<String> lagosLgas = [
    'Apapa LGA',
    'Eti-Osa LGA',
    'Ikeja LGA',
    'Lagos Island',
    'Kosofe LGA',
    'Lagos Mainland LGA',
    'Mushin LGA',
    'Surulere LGA',
    'Somolu LGA',
    'Agege LGA',
    'Alimosho LGA',
    'Amuwo-Odofin LGA',
    'Ibeju-Lekki LGA',
    'Ifako-Ijaiye',
    'Oshodi/Isolo LGA',
    'Ojo LGA',
    'Ajeromi-Ifelodun LGA',
    'Badagry LGA',
    'Epe LGA',
    'Ikorodu LGA',
  ];

  static List<DocumentationService> get all => _allServices
      .where((service) =>
          service.id != 'title-document' && service.id != 'gazette')
      .toList(growable: false);

  static const List<DocumentationService> _allServices = [
    DocumentationService(
      id: 'acquisition',
      title: 'Deed of Assignment',
      description:
          'Verify the Deed of Assignment and title history before purchase by checking legal chain, seller authority, ownership records, document authenticity, and existing encumbrances before money changes hands.',
      icon: Icons.verified_user_outlined,
      color: AppTheme.primaryColor,
      status: DocumentationServiceStatus.available,
      features: [
        'Root of Title (Legal Chain or Recitals)',
        'True Ownership',
        'Document Authenticity',
        'Existing Encumbrances',
      ],
      processSteps: [
        DocumentationProcessStep(
          step: 1,
          title: 'Collect seller and property evidence',
          description:
              'Submit seller details, property address, title claims, coordinates, draft agreement, and available copies of C of O, Governor Consent, Deed, survey plan, Gazette or allocation papers.',
          duration: '1-2 days',
        ),
        DocumentationProcessStep(
          step: 2,
          title: 'Land Registry and title search',
          description:
              'Check registered proprietor, folio/file references, previous transfers, encumbrances, caveats, court notices, mortgages, and whether the seller matches the recorded ownership chain.',
          duration: '5-14 working days',
        ),
        DocumentationProcessStep(
          step: 3,
          title: 'Deed and chain-of-title review',
          description:
              'Review the Deed of Assignment, root title, prior transfers, signatures, witnesses, registration status, missing Governor Consent and gaps that can break ownership continuity.',
          duration: '5-10 working days',
        ),
        DocumentationProcessStep(
          step: 4,
          title: 'Encumbrance and restriction review',
          description:
              'Check for mortgages, caveats, litigation notices, unpaid obligations, prior interests and other restrictions that may affect transfer of ownership.',
          duration: '3-7 working days',
        ),
        DocumentationProcessStep(
          step: 5,
          title: 'Risk report and recommendation',
          description:
              'Deliver a report showing ownership position, title type, chain-of-title notes, red flags, encumbrance exposure, and a proceed/hold/reject recommendation.',
          duration: '3-5 days',
        ),
      ],
      requirements: [
        'Property address, LGA and location details',
        'Seller or owner identification and contact details',
        'Available C of O, Governor Consent, Deed of Assignment, allocation papers or root title',
        'Letter of authority from owner/seller where official search requires it',
        'Purchase agreement or draft transaction details',
        'Applicant identification and purpose of search',
      ],
      benefits: [
        'Detects fake title references before payment',
        'Confirms whether seller authority matches registry records',
        'Flags encumbrance, litigation, authenticity and ownership-chain risks',
      ],
      processingTime:
          '72 hours, depending on registry search and document history depth',
      serviceTypes: [
        'Land Information Search',
        'Deed of Assignment Due Diligence',
        'Deed of Assignment Verification',
      ],
    ),
    DocumentationService(
      id: 'survey-plan',
      title: 'Survey Plan',
      description:
          'Confirm whether a Lagos survey plan is genuine through Office of the Surveyor General charting, surveyor credential checks, beacon/boundary confirmation, and acquisition or restriction review.',
      icon: Icons.description_outlined,
      color: Color(0xFF0E9F6E),
      status: DocumentationServiceStatus.available,
      features: [
        'Fresh survey processing',
        'Existing coordinates',
        'Office of Surveyor General charting',
        'Surveyor license and seal review',
        'Beacon and dimension confirmation',
        'Government acquisition and overlap check',
        'Rights-of-way and restricted-zone review',
        'Point retaking',
      ],
      processSteps: [
        DocumentationProcessStep(
          step: 1,
          title: 'Obtain survey plan details',
          description:
              'Collect the surveyor name and license number, survey plan number and date, name on survey, seal/signature, dimension measurements and beacon coordinates, especially beacons 1, 2, 3 and 4 for rectangular plots.',
          duration: '1-2 days',
        ),
        DocumentationProcessStep(
          step: 2,
          title: 'Prepare charting submission',
          description:
              'Prepare the copy of survey plan, letter of request for charting confirmation, property owner authorization letter, identification documents and payment evidence for official processing.',
          duration: '1-3 days',
        ),
        DocumentationProcessStep(
          step: 3,
          title: 'Submit to Surveyor General process',
          description:
              'Submit the charting application through the Office of the Surveyor General process, pay the designated fees, attach receipt and receive an acknowledgement or tracking reference.',
          duration: '3-7 working days',
        ),
        DocumentationProcessStep(
          step: 4,
          title: 'Site inspection if required',
          description:
              'The Surveyor General office or licensed survey team may verify GPS coordinates, physically confirm beacons, assess boundary disputes and compare the survey to the actual land.',
          duration: '7-21 days, depending on location',
        ),
        DocumentationProcessStep(
          step: 5,
          title: 'Receive charting report',
          description:
              'Receive a charting report confirming survey accuracy, government acquisition status, rights-of-way or restrictions, overlap with neighbouring properties and Lagos State master-plan compliance.',
          duration:
              '14-21 days typically; rush handling may take 7-14 days with additional fees',
        ),
      ],
      requirements: [
        'Copy of survey plan to be verified',
        'Name appearing on the survey plan',
        'Surveyor name, license number, seal/signature and survey plan number/date',
        'Coordinates for beacons 1, 2, 3 and 4 where available',
        'Dimension measurements and boundary/beacon description',
        'Letter of request for charting confirmation',
        'Property owner authorization letter',
        'Property address, LGA and owner/seller authorization where required',
        'Applicant identification',
        'Payment receipt or evidence of official fee payment',
      ],
      benefits: [
        'Confirms whether coordinates match the claimed location',
        'Reveals government acquisition status, the most critical charting finding',
        'Checks if beacons are correctly positioned and boundaries are clear',
        'Detects overlap with neighbouring parcels',
        'Flags rights-of-way, drainage, road expansion and utility corridor risks',
        'Checks compliance with Lagos State master plan',
        'Supports safer buying before title processing or development',
      ],
      processingTime: '14-21 days typically after charting submission',
      serviceTypes: [
        'Process Fresh Survey',
        'Process Survey with Existing Coordinates',
        'Chart Existing Survey Plan',
        'Verify Survey Directly',
        'Verify Survey by Retaking Points',
      ],
    ),
    DocumentationService(
      id: 'title-document',
      title: 'Title Document Processing',
      description:
          'Prepare and monitor Deem Grant, Governor Consent, and Regularisation paths after checking the supporting ownership, survey, registry and land-information records.',
      icon: Icons.workspace_premium_outlined,
      color: Color(0xFF7C3AED),
      status: DocumentationServiceStatus.available,
      features: [
        'Deem Grant',
        'Governor Consent',
        'Regularisation',
        'Registry and folio consistency review',
        'Encumbrance and pending-action checks',
        'Official land information and charting',
      ],
      processSteps: [
        DocumentationProcessStep(
          step: 1,
          title: 'Document type and title status review',
          description:
              'Choose the correct title path and confirm whether the property depends on C of O, Governor Consent, Deed, Gazette/excision, allocation or regularisation records.',
          duration: '1 day',
        ),
        DocumentationProcessStep(
          step: 2,
          title: 'Registry and land-information check',
          description:
              'Review registered owner, folio/file numbers, previous transfers, encumbrances, court notices, government acquisition exposure and survey consistency before lodgement.',
          duration: '5-14 working days',
        ),
        DocumentationProcessStep(
          step: 3,
          title: 'Document preparation',
          description:
              'Compile Deed of Assignment, purchase receipt, survey plan, identification, tax or applicant category details, authority letters and other required title files.',
          duration: '1 week',
        ),
        DocumentationProcessStep(
          step: 4,
          title: 'Lodgement and processing',
          description:
              'Submit and monitor the selected title document process with relevant authorities, tracking queries, corrections and acknowledgements.',
          duration: '2-4 weeks',
        ),
        DocumentationProcessStep(
          step: 5,
          title: 'Document delivery',
          description:
              'Receive approved documents and deliver them to the applicant.',
          duration: '1 week',
        ),
      ],
      requirements: [
        'Deed of Assignment',
        'Purchase Receipt',
        'Survey Plan record copy',
        'Owner/seller authorization letter where required',
        'Owner and applicant identification',
        'Land Information where applicable',
        'Charting result or coordinates where applicable',
        'Existing C of O for Governor Consent',
        'Land area and applicant category for official tariff',
      ],
      benefits: [
        'Expert title document guidance',
        'Requirement clarity before lodgement',
        'Structured processing updates',
      ],
      processingTime: '4-6 weeks from submission',
      serviceTypes: ['Deem Grant', 'Governor Consent', 'Regularisation'],
    ),
    DocumentationService(
      id: 'certificate-occupancy',
      title: 'Certificate of Occupancy',
      description:
          'Certificate of Occupancy processing services will be available soon.',
      icon: Icons.apartment_outlined,
      color: Color(0xFF2563EB),
      status: DocumentationServiceStatus.comingSoon,
      features: [
        'Application review',
        'Land documentation',
        'Authority processing'
      ],
      processSteps: [],
      requirements: [],
      benefits: [],
      processingTime: 'Coming soon',
      serviceTypes: [],
    ),
    DocumentationService(
      id: 'gazette',
      title: 'Gazette Services',
      description:
          'Verify excision or Gazette-backed land by checking publication details, community/family coverage, plot coordinates and whether the specific plot falls inside the excised area.',
      icon: Icons.newspaper_outlined,
      color: Color(0xFFF39322),
      status: DocumentationServiceStatus.available,
      features: [
        'Excision/Gazette verification',
        'Gazette search',
        'Plot-within-excision confirmation',
        'Family/community authority review',
        'Survey reference check',
      ],
      processSteps: [
        DocumentationProcessStep(
          step: 1,
          title: 'Collect excision/Gazette details',
          description:
              'Submit excision number, Gazette date/publication number, family or community name, total excised area and plot allocation details.',
          duration: '1-2 days',
        ),
        DocumentationProcessStep(
          step: 2,
          title: 'Gazette archive search',
          description:
              'Search relevant Gazette records to confirm the publication exists and that names, dates and area coverage match the seller claim.',
          duration: '3-7 working days',
        ),
        DocumentationProcessStep(
          step: 3,
          title: 'Coordinate and plot correspondence',
          description:
              'Compare the survey coordinates and allocation details against the excised area to confirm the specific plot falls inside the published excision.',
          duration: '5-14 working days',
        ),
        DocumentationProcessStep(
          step: 4,
          title: 'Authority and risk review',
          description:
              'Review family/community authority, missing allocation links, "excision in process" claims, and inconsistencies between survey plan and Gazette records.',
          duration: '2-5 days',
        ),
        DocumentationProcessStep(
          step: 5,
          title: 'Gazette verification report',
          description:
              'Deliver a report confirming publication status, plot coverage, red flags and next steps for acquisition or title processing.',
          duration: '2-3 days',
        ),
      ],
      requirements: [
        'Excision number or Gazette reference',
        'Gazette date and publication number if available',
        'Family/community name and allocation document',
        'Survey plan and plot coordinates',
        'Property address/LGA and plot description',
        'Seller or family authority documents',
        'Applicant identification',
      ],
      benefits: [
        'Confirms whether excision or Gazette claim is genuine',
        'Checks that the specific plot falls within the excised area',
        'Flags suspicious "excision in process" and wrong-location claims',
      ],
      processingTime: '2-4 weeks from submission',
      serviceTypes: [
        'Excision/Gazette Verification',
        'Gazette Archive Search',
        'Plot Within Excision Confirmation',
      ],
    ),
  ];

  static DocumentationService byId(String id) {
    return _allServices.firstWhere((service) => service.id == id,
        orElse: () => all.first);
  }

  static String formatCurrency(int amount) => _currency.format(amount);

  static DocumentationFeeEstimate? estimateFee({
    required DocumentationService service,
    required String serviceType,
    required double? landArea,
    required String? clientType,
  }) {
    if (!service.isAvailable) return null;

    final items = <MapEntry<String, int>>[];

    if (landArea == null || landArea <= 0) return null;

    final corporate = (clientType ?? '').toLowerCase().contains('corporate');
    final landInfo = _officialTariffFee(
      landArea,
      corporate: corporate,
      charting: false,
    );
    final charting = _officialTariffFee(
      landArea,
      corporate: corporate,
      charting: true,
    );

    if (service.id == 'acquisition') {
      items.add(MapEntry('OSSG Land Information', landInfo));
      if (serviceType.contains('Deed of Assignment')) {
        items.add(const MapEntry(
            'Legal chain-of-title review (professional estimate)', 75000));
      }
      return _withoutTax(items);
    }

    if (service.id == 'survey-plan') {
      if (serviceType.contains('Chart Existing')) {
        items.add(MapEntry('OSSG Charting Information', charting));
        return _withoutTax(items);
      }
      var base = _surveyBaseFee(landArea);
      if (serviceType.contains('Fresh')) {
        final coordinates = _roundUpToNearest((base * 0.094).round(), 10000);
        base = base + (base * 0.29).round();
        items.add(MapEntry('Coordinates Picking Service', coordinates));
        items.add(MapEntry('Fresh Survey Plan Processing', base));
      } else if (serviceType.contains('Existing')) {
        items.add(MapEntry('Survey Plan with Existing Coordinates',
            base + (base * 0.29).round()));
      } else if (serviceType.contains('Retaking')) {
        final coordinates = _roundUpToNearest((base * 0.094).round(), 10000);
        items.add(MapEntry('Coordinates Picking Service', coordinates));
        items.add(const MapEntry('Survey Plan Retaking Verification', 10000));
      } else {
        items.add(const MapEntry('Survey Plan Direct Verification', 10000));
      }
      return _withoutTax(items);
    }

    if (service.id == 'title-document') {
      items.add(MapEntry('OSSG Land Information', landInfo));
      items.add(MapEntry('OSSG Charting Information', charting));
      items.add(const MapEntry('Title document advisory', 50000));
      items.add(const MapEntry('Document preparation review', 35000));
      return _withoutTax(items);
    }

    if (service.id == 'gazette') {
      items.add(const MapEntry('Gazette archive search estimate', 30000));
      if (serviceType.contains('Plot Within')) {
        items.add(MapEntry('Coordinate-to-excision charting check', charting));
      }
      items.add(const MapEntry('Excision authority review estimate', 35000));
      return _withoutTax(items);
    }

    return null;
  }

  static DocumentationFeeEstimate _withoutTax(
      List<MapEntry<String, int>> items) {
    final subtotal = items.fold<int>(0, (sum, item) => sum + item.value);
    return DocumentationFeeEstimate(
        items: items, subtotal: subtotal, tax: 0, total: subtotal);
  }

  /// Official OSSG tariff supplied in the June 2026 Land and Charting schedule.
  static int _officialTariffFee(double area,
      {required bool corporate, required bool charting}) {
    final ranges =
        charting ? _chartingRanges(corporate) : _landInfoRanges(corporate);
    return ranges
        .firstWhere((range) => area <= range.$1, orElse: () => ranges.last)
        .$2;
  }

  static List<(num, int)> _landInfoRanges(bool corporate) {
    return corporate
        ? const [
            (1000, 60000),
            (2000, 70000),
            (3000, 90000),
            (4000, 100000),
            (5000, 120000),
            (10000, 140000),
            (50000, 160000),
            (100000, 240000),
            (200000, 320000),
            (300000, 400000),
            (1000000, 600000),
            (double.infinity, 1000000)
          ]
        : const [
            (1000, 30000),
            (2000, 35000),
            (3000, 45000),
            (4000, 50000),
            (5000, 60000),
            (10000, 70000),
            (50000, 80000),
            (100000, 120000),
            (200000, 160000),
            (300000, 200000),
            (1000000, 300000),
            (double.infinity, 500000)
          ];
  }

  static List<(num, int)> _chartingRanges(bool corporate) {
    return corporate
        ? const [
            (1000, 30000),
            (2000, 35000),
            (3000, 45000),
            (4000, 50000),
            (5000, 60000),
            (10000, 70000),
            (50000, 80000),
            (100000, 120000),
            (200000, 160000),
            (300000, 200000),
            (1000000, 300000),
            (double.infinity, 500000)
          ]
        : const [
            (1000, 15000),
            (2000, 17500),
            (3000, 22500),
            (4000, 25000),
            (5000, 30000),
            (10000, 35000),
            (50000, 40000),
            (100000, 60000),
            (200000, 80000),
            (300000, 100000),
            (1000000, 150000),
            (double.infinity, 250000)
          ];
  }

  static int _surveyBaseFee(double area) {
    if (area <= 700) return 425000;
    if (area <= 1500) return 529625;
    if (area <= 2100) return 768770;
    if (area <= 2800) return 956985;
    if (area <= 3500) return 1118350;
    if (area <= 4200) return 1279720;
    if (area <= 5000) return 1451660;
    if (area <= 10000) return 1858790;
    if (area <= 20000) return 2533920;
    if (area <= 40000) return 3820970;
    if (area <= 60000) return 5108010;
    if (area <= 80000) return 6395050;
    if (area <= 100000) return 7682100;
    return 8932100;
  }

  static int _roundUpToNearest(int value, int nearest) {
    return ((value + nearest - 1) ~/ nearest) * nearest;
  }
}
