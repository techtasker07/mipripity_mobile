import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/verification_provider.dart';
import '../../providers/auth_provider.dart';
import '../../config/theme.dart';
import '../../models/documentation_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/brand_pattern.dart';
import 'create_verification_screen.dart';
import 'verification_detail_screen.dart';

class VerificationScreen extends StatefulWidget {
  final bool showRequests;

  const VerificationScreen({super.key, this.showRequests = false});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  int _selectedTab = 0;

  static const Color _ink = AppTheme.primaryColor;
  static const Color _rose = Color(0xFFD81B8A);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUser != null) {
        Provider.of<VerificationProvider>(context, listen: false)
            .fetchUserVerifications(auth.currentUser!.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      body: CustomScrollView(
        slivers: widget.showRequests
            ? [
                _buildAppBar(requestMode: true),
                SliverToBoxAdapter(child: _buildRequestsOverview()),
                SliverToBoxAdapter(child: _buildModernTabs()),
                _buildTabContent(),
              ]
            : [
                _buildAppBar(),
                SliverToBoxAdapter(child: _buildDirectoryIntro()),
                SliverToBoxAdapter(child: _buildDocumentationServices()),
                const SliverToBoxAdapter(child: SizedBox(height: 104)),
              ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
    );
  }

  Widget _buildDirectoryIntro() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _rose.withValues(alpha: 0.42)),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: BrandPatternPainter()),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    _verificationStickerForId('documentation'),
                    width: 52,
                    height: 52,
                    fit: BoxFit.contain,
                    cacheWidth: 104,
                    cacheHeight: 104,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verify before you commit.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            height: 1.15,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Review deed, title history, survey and registry checks with tracked request follow-up.',
                          style: TextStyle(
                            color: Color(0xFFC8D6EA),
                            fontSize: 10.8,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _DirectoryPill(label: 'Official checks'),
                  _DirectoryPill(label: 'Tracked cases'),
                  _DirectoryPill(label: 'Legal trail'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentationServices() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7ECF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF243047).withValues(alpha: 0.05),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 28,
                decoration: BoxDecoration(
                  color: _rose,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose Path',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tap a section to view requirements, process and next actions.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10.4,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _LandInformationSearchCard(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CreateVerificationScreen(
                  initialServiceId: 'acquisition',
                  initialServiceType: 'Land Information Search',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...DocumentationServices.all.map(
            (service) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DocumentationServiceCard(
                service: service,
                onTap: () => _showServiceDetails(service),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showServiceDetails(DocumentationService service) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DocumentationServiceDetailsScreen(
          service: service,
          onApplyFresh:
              service.isAvailable && _freshProcessType(service) != null
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CreateVerificationScreen(
                            initialServiceId: service.id,
                            initialServiceType: _freshProcessType(service),
                          ),
                        ),
                      );
                    }
                  : null,
          onVerifyExisting: service.isAvailable &&
                  _verificationProcessType(service) != null
              ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateVerificationScreen(
                        initialServiceId: service.id,
                        initialServiceType: _verificationProcessType(service),
                      ),
                    ),
                  );
                }
              : null,
        ),
      ),
    );
  }

  String? _freshProcessType(DocumentationService service) {
    switch (service.id) {
      case 'acquisition':
        return 'Deed of Assignment Due Diligence';
      case 'survey-plan':
        return 'Process Fresh Survey';
      default:
        return service.serviceTypes.isNotEmpty
            ? service.serviceTypes.first
            : null;
    }
  }

  String? _verificationProcessType(DocumentationService service) {
    switch (service.id) {
      case 'acquisition':
        return 'Deed of Assignment Verification';
      case 'survey-plan':
        return 'Chart Existing Survey Plan';
      default:
        return null;
    }
  }

  Widget _buildAppBar({bool requestMode = false}) {
    return SliverAppBar(
      expandedHeight: 78,
      toolbarHeight: 78,
      pinned: true,
      elevation: 0,
      backgroundColor: AppTheme.primaryColor,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: BrandPatternBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                      child: Row(
                        children: [
                          _buildHeaderBackButton(context),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  requestMode
                                      ? 'My Verification Requests'
                                      : 'Due Diligence',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                              ],
                            ),
                          ),
                          if (!requestMode) _buildMyRequestsButton(),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMyRequestsButton() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const VerificationScreen(showRequests: true),
          ),
        );
      },
      child: SizedBox(
        width: 58,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icons/verification screen/my requests.png',
                width: 26,
                height: 26,
                fit: BoxFit.contain,
                cacheWidth: 52,
                cacheHeight: 52,
              ),
              const SizedBox(height: 2),
              const Text(
                'My Requests',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 8.4,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBackButton(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => Navigator.of(context).maybePop(),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildRequestsOverview() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _rose.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Image.asset(
            _verificationStickerForId('my-requests'),
            width: 46,
            height: 46,
            fit: BoxFit.contain,
            cacheWidth: 92,
            cacheHeight: 92,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Personal request tracker',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Counts are shown inside each status tab for cleaner tracking.',
                  style: TextStyle(
                    color: Color(0xFFC8D6EA),
                    fontSize: 10.6,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernTabs() {
    return Consumer<VerificationProvider>(
      builder: (context, provider, _) {
        return Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF3FA),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE0E7F2)),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.8),
                blurRadius: 8,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildTabButton('All', provider.requests.length, 0),
              ),
              Expanded(
                child: _buildTabButton('Pending', provider.pendingCount, 1),
              ),
              Expanded(
                child: _buildTabButton('Verified', provider.verifiedCount, 2),
              ),
              Expanded(
                child: _buildTabButton('Rejected', provider.rejectedCount, 3),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabButton(String label, int count, int index) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? _ink : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _ink.withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.2,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                  color: isSelected ? Colors.white : const Color(0xFF667085),
                  height: 1.1,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                constraints: const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? _rose : _rose.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  count.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? Colors.white : _rose,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    return SliverFillRemaining(
      child: Consumer<VerificationProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                  color: _VerificationScreenState._ink),
            );
          }

          if (provider.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline,
                        size: 44, color: _rose.withValues(alpha: 0.55)),
                    const SizedBox(height: 12),
                    Text(
                      'Error: ${provider.error}',
                      style: const TextStyle(
                          fontSize: 11.5, color: AppTheme.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () {
                        final auth =
                            Provider.of<AuthProvider>(context, listen: false);
                        if (auth.currentUser != null) {
                          provider.fetchUserVerifications(auth.currentUser!.id);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _ink,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Retry',
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w400)),
                    ),
                  ],
                ),
              ),
            );
          }

          List<dynamic> requests;
          switch (_selectedTab) {
            case 1:
              requests = provider.getRequestsByStatus('pending');
              break;
            case 2:
              requests = provider.getRequestsByStatus('verified');
              break;
            case 3:
              requests = provider.getRequestsByStatus('rejected');
              break;
            default:
              requests = provider.requests;
          }

          return _buildRequestsList(requests);
        },
      ),
    );
  }

  Widget _buildRequestsList(List<dynamic> requests) {
    if (requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: _ink.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _ink.withValues(alpha: 0.08)),
                ),
                child: const Icon(
                  Icons.verified_outlined,
                  size: 30,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'No verification requests',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Create a new request to get started',
                style: TextStyle(
                  color: AppTheme.textSecondary.withValues(alpha: 0.8),
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: _ink,
      onRefresh: () async {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        if (auth.currentUser != null) {
          await Provider.of<VerificationProvider>(context, listen: false)
              .fetchUserVerifications(auth.currentUser!.id);
        }
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 88),
        itemCount: requests.length,
        itemBuilder: (context, index) {
          final request = requests[index];
          return _VerificationCard(request: request);
        },
      ),
    );
  }
}

class _DirectoryPill extends StatelessWidget {
  final String label;

  const _DirectoryPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _VerificationScreenState._rose.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: _VerificationScreenState._rose,
            size: 12,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9.8,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

Color _serviceAccent(DocumentationService service) {
  switch (service.id) {
    case 'acquisition':
    case 'title-document':
    case 'gazette':
      return _VerificationScreenState._rose;
    default:
      return _VerificationScreenState._ink;
  }
}

String _verificationStickerForId(String id) {
  switch (id) {
    case 'acquisition':
      return 'assets/icons/verification screen/acquisition.png';
    case 'survey-plan':
      return 'assets/icons/verification screen/survey plan.png';
    case 'certificate-occupancy':
      return 'assets/icons/verification screen/certificate of occupancy.png';
    case 'gazette':
      return 'assets/icons/verification screen/gazette.png';
    case 'my-requests':
      return 'assets/icons/verification screen/my requests.png';
    case 'title-document':
    case 'documentation':
    default:
      return 'assets/icons/verification screen/documentation.png';
  }
}

class _LandInformationSearchCard extends StatelessWidget {
  final VoidCallback onTap;

  const _LandInformationSearchCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7FB),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _VerificationScreenState._rose.withValues(alpha: 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: _VerificationScreenState._rose.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _VerificationScreenState._rose.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.manage_search_rounded,
                  color: _VerificationScreenState._rose,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Land Information Search',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Request official property history, ownership trail, encumbrance flags and land record details.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10.6,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: _VerificationScreenState._rose,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Open',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentationServiceCard extends StatelessWidget {
  final DocumentationService service;
  final VoidCallback onTap;

  const _DocumentationServiceCard({
    required this.service,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _serviceAccent(service);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF243047).withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 10,
                bottom: 10,
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: 8),
                  Image.asset(
                    _verificationStickerForId(service.id),
                    width: 54,
                    height: 54,
                    fit: BoxFit.contain,
                    cacheWidth: 108,
                    cacheHeight: 108,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                service.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.18,
                                ),
                              ),
                            ),
                            if (!service.isAvailable)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _VerificationScreenState._rose
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: _VerificationScreenState._rose
                                        .withValues(alpha: 0.2),
                                  ),
                                ),
                                child: const Text(
                                  'Soon',
                                  style: TextStyle(
                                    color: _VerificationScreenState._rose,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          service.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 10.8,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 11),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 6),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Text(
                                  service.processingTime,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 9.6,
                                    fontWeight: FontWeight.w500,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 6),
                              decoration: BoxDecoration(
                                color: _VerificationScreenState._ink,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Open',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.6,
                                      fontWeight: FontWeight.w500,
                                      height: 1,
                                    ),
                                  ),
                                  SizedBox(width: 3),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentationServiceDetailsScreen extends StatelessWidget {
  final DocumentationService service;
  final VoidCallback? onApplyFresh;
  final VoidCallback? onVerifyExisting;

  const _DocumentationServiceDetailsScreen({
    required this.service,
    required this.onApplyFresh,
    required this.onVerifyExisting,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _serviceAccent(service);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: 72,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Text(
          service.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE7ECF5)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF243047).withValues(alpha: 0.06),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                Image.asset(
                  _verificationStickerForId(service.id),
                  width: 58,
                  height: 58,
                  fit: BoxFit.contain,
                  cacheWidth: 116,
                  cacheHeight: 116,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        service.processingTime,
                        style: TextStyle(
                          color: accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            service.description,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11.5,
              height: 1.42,
            ),
          ),
          const SizedBox(height: 18),
          if (service.isAvailable) ...[
            _SheetSection(
              title: 'Choose Your Request Type',
              children: [
                if (onVerifyExisting != null)
                  _SpecialServiceAction(
                    title: _verifyActionTitle(service),
                    description: _verifyActionDescription(service),
                    icon: Icons.fact_check_outlined,
                    accent: accent,
                    actionLabel: _verifyActionLabel(service),
                    processingTime: 'Under 48 hours',
                    processItems: _verifyProcessItems(service),
                    requirementItems: _verifyRequirementItems(service),
                    onTap: onVerifyExisting!,
                  ),
                if (onVerifyExisting != null && onApplyFresh != null)
                  const SizedBox(height: 12),
                if (onApplyFresh != null)
                  _SpecialServiceAction(
                    title: _freshActionTitle(service),
                    description: _freshActionDescription(service),
                    icon: Icons.add_business_outlined,
                    accent: AppTheme.primaryColor,
                    actionLabel: _freshActionLabel(service),
                    processingTime: service.processingTime,
                    processItems: _freshProcessItems(service),
                    requirementItems: _freshRequirementItems(service),
                    onTap: onApplyFresh!,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            _SheetSection(
              title: _featuresSectionTitle(service),
              children: service.features
                  .map((item) => _SheetBullet(text: item, color: accent))
                  .toList(),
            ),
            const SizedBox(height: 18),
            _SheetSection(
              title: _benefitsSectionTitle(service),
              children: service.benefits
                  .map((item) => _SheetBullet(text: item, color: accent))
                  .toList(),
            ),
          ] else ...[
            const SizedBox(height: 28),
            const Center(
              child: Text(
                'This service is currently under development.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _featuresSectionTitle(DocumentationService service) {
  if (service.id == 'acquisition') return 'Deed Verification Checks';
  if (service.id == 'survey-plan') return 'Survey Verification Scope';
  return 'Service Scope';
}

String _verifyActionTitle(DocumentationService service) {
  if (service.id == 'acquisition') return 'Verify Existing Deed';
  if (service.id == 'survey-plan') return 'Verify Existing Survey';
  return 'Verify Existing Document';
}

String _verifyActionDescription(DocumentationService service) {
  if (service.id == 'acquisition') {
    return 'Use this when you already have a Deed of Assignment and need the ownership chain, root title and registry consistency reviewed before purchase.';
  }
  if (service.id == 'survey-plan') {
    return 'Use this when you already have a survey plan and need charting to confirm name on survey, coordinates, acquisition status, overlap and restrictions.';
  }
  return 'Use this when you already have a document and need it checked before making a decision.';
}

String _verifyActionLabel(DocumentationService service) {
  if (service.id == 'acquisition') return 'Verify';
  if (service.id == 'survey-plan') return 'Verify';
  return 'Verify document';
}

String _freshActionTitle(DocumentationService service) {
  if (service.id == 'acquisition') return 'Apply for fresh processing';
  if (service.id == 'survey-plan') return 'Apply for fresh survey process';
  return 'Apply for fresh processing';
}

String _freshActionDescription(DocumentationService service) {
  if (service.id == 'acquisition') {
    return 'Use this when you want to begin a new deed due-diligence process from property/seller details, supporting documents and transaction information.';
  }
  if (service.id == 'survey-plan') {
    return 'Use this when you want to start a fresh survey process for the property instead of only checking an already prepared survey plan.';
  }
  return 'Use this when you want to start a new processing request rather than verify an existing document.';
}

String _freshActionLabel(DocumentationService service) {
  if (service.id == 'acquisition') return 'Apply';
  if (service.id == 'survey-plan') return 'Apply';
  return 'Apply';
}

String _benefitsSectionTitle(DocumentationService service) {
  if (service.id == 'acquisition') return 'Ownership Risk Protection';
  if (service.id == 'survey-plan') return 'What Charting Reveals';
  return 'Benefits';
}

List<String> _verifyProcessItems(DocumentationService service) {
  if (service.id == 'acquisition') {
    return const [
      'Submit the name on deed, deed/document number, location, coordinates and soft copy of the document.',
      'Review the deed against root-title references, seller chain and registry consistency.',
      'Return a verification note within 48 hours with the main ownership-chain observations.',
    ];
  }
  if (service.id == 'survey-plan') {
    return const [
      'Submit the name on survey, survey/document number, property location, manual coordinates and survey soft copy.',
      'Check the surveyor details, coordinate pattern and charting risk indicators.',
      'Return a verification note within 48 hours covering acquisition, overlap and restriction signals.',
    ];
  }
  return const [
    'Submit document identity, location details, coordinates and soft copy.',
    'Review the uploaded record against the expected document trail.',
    'Return a verification note within 48 hours.',
  ];
}

List<String> _verifyRequirementItems(DocumentationService service) {
  if (service.id == 'survey-plan') {
    return const [
      'Name on survey',
      'Survey/document number',
      'Manual coordinates, preferably two or four points',
      'Property location or LGA',
      'Surveyor name where available',
      'Soft copy of the survey plan',
    ];
  }
  return const [
    'Name on document',
    'Document number',
    'Manual coordinates, preferably two or four points',
    'Property location or LGA',
    'Soft copy of the document',
  ];
}

List<String> _freshProcessItems(DocumentationService service) {
  if (service.id == 'acquisition') {
    return const [
      'Collect buyer/applicant, owner/seller, property and transaction details.',
      'Review title history, root-title references and supporting documents before packaging the request.',
      'Track the official follow-up until acknowledgement, review feedback and final response are available.',
    ];
  }
  if (service.id == 'survey-plan') {
    return const [
      'Collect property owner, property address, LGA, land area and boundary details.',
      'Prepare the fresh survey processing request with the relevant supporting documents.',
      'Track acknowledgement, field review or charting follow-up and the final survey outcome.',
    ];
  }
  return const [
    'Collect full applicant, property and supporting document details.',
    'Package the official processing request.',
    'Track acknowledgement and final response.',
  ];
}

List<String> _freshRequirementItems(DocumentationService service) {
  if (service.id == 'acquisition') {
    return const [
      'Applicant contact details',
      'Property title/name and full address',
      'Owner and seller information',
      'Seller contact information',
      'Land area and coordinates or boundary information',
      'Existing title or root-title references',
      'Supporting ID, authorization and transaction documents',
    ];
  }
  if (service.id == 'survey-plan') {
    return const [
      'Applicant contact details',
      'Property title/name and full address',
      'LGA, land area and title type',
      'Boundary coordinates or plot measurements',
      'Owner name and any existing survey references',
      'Supporting property documents and authorization letter',
    ];
  }
  return const [
    'Applicant contact details',
    'Property information',
    'Supporting documents',
  ];
}

class _SpecialServiceAction extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final String actionLabel;
  final String processingTime;
  final List<String> processItems;
  final List<String> requirementItems;
  final VoidCallback onTap;

  const _SpecialServiceAction({
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.actionLabel,
    required this.processingTime,
    required this.processItems,
    required this.requirementItems,
    required this.onTap,
  });

  @override
  State<_SpecialServiceAction> createState() => _SpecialServiceActionState();
}

class _SpecialServiceActionState extends State<_SpecialServiceAction> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: widget.accent.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.accent.withValues(alpha: 0.22)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(widget.icon, color: widget.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(widget.title,
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w400)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(widget.description,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11, height: 1.4)),
            const SizedBox(height: 12),
            if (_expanded) ...[
              _ActionProcessPanel(
                color: widget.accent,
                processingTime: widget.processingTime,
                processItems: widget.processItems,
                requirementItems: widget.requirementItems,
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.info_outline_rounded,
                      color: widget.accent,
                      size: 18,
                    ),
                    label: Text(_expanded ? 'Hide process' : 'View process'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: widget.accent,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.onTap,
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                    ),
                    label: Text(widget.actionLabel),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _ActionProcessPanel extends StatelessWidget {
  final Color color;
  final String processingTime;
  final List<String> processItems;
  final List<String> requirementItems;

  const _ActionProcessPanel({
    required this.color,
    required this.processingTime,
    required this.processItems,
    required this.requirementItems,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Process time: $processingTime',
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Process',
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          ...processItems.map((item) => _SheetBullet(text: item, color: color)),
          const SizedBox(height: 8),
          Text(
            'Requirements',
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          ...requirementItems
              .map((item) => _SheetBullet(text: item, color: color)),
        ],
      ),
    );
  }
}

class _SheetSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SheetSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    );
  }
}

class _SheetBullet extends StatelessWidget {
  final String text;
  final Color color;

  const _SheetBullet({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, color: color, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationCard extends StatelessWidget {
  final dynamic request;

  const _VerificationCard({required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7ECF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF243047).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => VerificationDetailScreen(request: request),
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        request.propertyTitle,
                        style: const TextStyle(
                          fontSize: 12.8,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary,
                          height: 1.22,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusBadge(status: request.status),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 12,
                      color: AppTheme.textSecondary.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        request.propertyAddress,
                        style: TextStyle(
                          color: AppTheme.textSecondary.withValues(alpha: 0.9),
                          fontSize: 10.3,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F7FD),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: const Color(0xFFE0E7F2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.description_outlined,
                              size: 11,
                              color: _VerificationScreenState._ink,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                request.verificationType,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _VerificationScreenState._ink,
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 11,
                          color: AppTheme.textSecondary.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(request.createdAt),
                          style: TextStyle(
                            color:
                                AppTheme.textSecondary.withValues(alpha: 0.8),
                            fontSize: 9.8,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (status) {
      case 'pending':
        color = const Color(0xFFD81B8A);
        icon = Icons.schedule;
        break;
      case 'in_progress':
        color = _VerificationScreenState._ink;
        icon = Icons.hourglass_empty;
        break;
      case 'verified':
        color = _VerificationScreenState._ink;
        icon = Icons.check_circle;
        break;
      case 'rejected':
        color = _VerificationScreenState._rose;
        icon = Icons.cancel;
        break;
      default:
        color = const Color(0xFFD81B8A);
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 8.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
