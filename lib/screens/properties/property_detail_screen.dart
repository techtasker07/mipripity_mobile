import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/theme.dart';
import '../../models/property_model.dart';
import '../../providers/property_provider.dart';
import '../../widgets/app_bottom_nav.dart';

class PropertyDetailScreen extends StatefulWidget {
  final String propertyId;
  const PropertyDetailScreen({super.key, required this.propertyId});

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  PropertyModel? _property;
  bool _loading = true;
  int _currentImageIndex = 0;
  bool _hasVoted = false;
  List<Map<String, dynamic>> _voteOptions = [];
  Map<String, int> _voteDistribution = {};
  final _pageCtrl = PageController();
  final _scrollController = ScrollController();
  bool _isScrolling = false;

  @override
  void initState() {
    super.initState();
    _loadProperty();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.offset > 50 && !_isScrolling) {
      setState(() => _isScrolling = true);
    } else if (_scrollController.offset <= 50 && _isScrolling) {
      setState(() => _isScrolling = false);
    }
  }

  Future<void> _loadProperty() async {
    final provider = Provider.of<PropertyProvider>(context, listen: false);
    final property = await provider.getPropertyById(widget.propertyId);

    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;

      if (property != null) {
        final opts = await supabase
            .from('vote_options')
            .select()
            .eq('category_id', property.categoryId);

        bool voted = false;
        if (userId != null) {
          final existing = await supabase
              .from('votes')
              .select('id')
              .eq('user_id', userId)
              .eq('property_id', widget.propertyId)
              .maybeSingle();
          voted = existing != null;
        }

        final voteStats = await supabase
            .from('votes')
            .select('vote_option_id')
            .eq('property_id', widget.propertyId);

        final Map<String, int> distribution = {};
        for (final vote in voteStats) {
          final optionId = vote['vote_option_id'] as String;
          distribution[optionId] = (distribution[optionId] ?? 0) + 1;
        }

        if (mounted) {
          setState(() {
            _property = property;
            _voteOptions = List<Map<String, dynamic>>.from(opts);
            _hasVoted = voted;
            _voteDistribution = distribution;
            _loading = false;
          });
        }
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _property = property;
          _loading = false;
        });
      }
    }
  }

  Future<void> _vote(String optionId) async {
    final provider = Provider.of<PropertyProvider>(context, listen: false);
    final success = await provider.voteOnProperty(widget.propertyId, optionId);
    if (success && mounted) {
      setState(() => _hasVoted = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vote submitted successfully!'),
          backgroundColor: Color(0xFFD81B8A),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadProperty();
    }
  }

  String _formatWorth(double worth) {
    if (worth >= 1e9) return '₦${(worth / 1e9).toStringAsFixed(1)}B';
    if (worth >= 1e6) return '₦${(worth / 1e6).toStringAsFixed(1)}M';
    if (worth >= 1e3) return '₦${(worth / 1e3).toStringAsFixed(0)}K';
    return '₦${worth.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        bottomNavigationBar: AppBottomNav(currentIndex: 1),
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor)),
      );
    }
    if (_property == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Property')),
        bottomNavigationBar: const AppBottomNav(currentIndex: 1),
        body: const Center(child: Text('Property not found')),
      );
    }

    final p = _property!;
    final images = p.images.isNotEmpty ? p.images : null;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    ClipPath(
                      clipper: _CurvedBottomClipper(),
                      child: Container(
                        height: 340,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (images != null)
                              PageView.builder(
                                controller: _pageCtrl,
                                itemCount: images.length,
                                physics: const BouncingScrollPhysics(),
                                onPageChanged: (i) =>
                                    setState(() => _currentImageIndex = i),
                                itemBuilder: (_, i) => AnimatedBuilder(
                                  animation: _pageCtrl,
                                  builder: (context, child) {
                                    double value = 0.0;
                                    if (_pageCtrl.position.haveDimensions) {
                                      value = i - (_pageCtrl.page ?? 0);
                                    }

                                    double scale = 1.0 -
                                        (value.abs() * 0.15).clamp(0.0, 0.15);
                                    double opacity = 1.0 -
                                        (value.abs() * 0.3).clamp(0.0, 0.3);
                                    double offset = value * 50;

                                    return Transform.translate(
                                      offset: Offset(offset, 0),
                                      child: Transform.scale(
                                        scale: scale,
                                        child: Opacity(
                                          opacity: opacity,
                                          child: Image.network(
                                            images[i].imageUrl,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            errorBuilder: (_, __, ___) =>
                                                _imgPlaceholder(),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            else
                              _imgPlaceholder(),

                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.3),
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.5),
                                  ],
                                  stops: const [0.0, 0.5, 1.0],
                                ),
                              ),
                            ),

                            if (images != null && images.length > 1)
                              Positioned(
                                bottom: 30,
                                left: 0,
                                right: 0,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    images.length,
                                    (i) => AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 3),
                                      width: i == _currentImageIndex ? 24 : 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        gradient: i == _currentImageIndex
                                            ? const LinearGradient(
                                                colors: [
                                                  Color(0xFFD81B8A),
                                                  Color(0xFFFF69B4),
                                                ],
                                              )
                                            : null,
                                        color: i == _currentImageIndex
                                            ? null
                                            : Colors.white
                                                .withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(4),
                                        boxShadow: i == _currentImageIndex
                                            ? [
                                                BoxShadow(
                                                  color: const Color(0xFFD81B8A)
                                                      .withValues(alpha: 0.5),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            if (p.categoryName != null)
                              Positioned(
                                top: 60,
                                right: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFD81B8A),
                                        Color(0xFFFF69B4)
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFD81B8A)
                                            .withValues(alpha: 0.5),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.category_rounded,
                                          color: Colors.white, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        p.categoryName!,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.95),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back_ios_new,
                                    color: AppTheme.primaryColor, size: 18),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.95),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.share_rounded,
                                    color: AppTheme.primaryColor, size: 18),
                                onPressed: () {
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.all(12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 10),

                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.primaryColor
                                            .withValues(alpha: 0.1),
                                        const Color(0xFFD81B8A)
                                            .withValues(alpha: 0.1),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.location_on,
                                      color: Color(0xFFD81B8A), size: 16),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    p.location,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            Row(
                              children: [
                                if (p.currentWorth != null) ...[
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            AppTheme.primaryColor,
                                            Color(0xFF0000A0),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppTheme.primaryColor
                                                .withValues(alpha: 0.3),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Estimated Worth',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _formatWorth(p.currentWorth!),
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.secondaryColor
                                            .withValues(alpha: 0.15),
                                        const Color(0xFFD81B8A)
                                            .withValues(alpha: 0.15),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.secondaryColor
                                          .withValues(alpha: 0.3),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.how_to_vote,
                                          color: AppTheme.secondaryColor,
                                          size: 22),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${p.voteCount}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.secondaryColor,
                                        ),
                                      ),
                                      const Text(
                                        'Votes',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      _buildSection(
                        'Property Details',
                        Icons.info_outline,
                        child: Column(
                          children: [
                            if (p.yearOfConstruction != null)
                              _detailRow(
                                  'Year Built',
                                  '${p.yearOfConstruction}',
                                  Icons.calendar_today_outlined),
                            if (p.type != null)
                              _detailRow('Property Type', p.type!,
                                  Icons.home_work_outlined),
                            if (p.ownerName != null && p.ownerName!.isNotEmpty)
                              _detailRow('Listed By', p.ownerName!,
                                  Icons.person_outline),
                            if (p.ownerEmail != null &&
                                p.ownerEmail!.isNotEmpty)
                              _detailRow('Contact', p.ownerEmail!,
                                  Icons.email_outlined),
                          ],
                        ),
                      ),

                      _buildSection(
                        'Description',
                        Icons.description_outlined,
                        child: Text(
                          p.description,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            height: 1.6,
                          ),
                        ),
                      ),

                      if (_voteOptions.isNotEmpty)
                        _buildSection(
                          'Community Poll',
                          Icons.poll_outlined,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _hasVoted
                                    ? 'Thank you for voting! See how others voted:'
                                    : 'What do you think about this property?',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_hasVoted && _voteDistribution.isNotEmpty)
                                ..._voteOptions.map((opt) {
                                  final optionId = opt['id'] as String;
                                  final count =
                                      _voteDistribution[optionId] ?? 0;
                                  final total = _voteDistribution.values
                                      .fold(0, (a, b) => a + b);
                                  final percentage = total > 0
                                      ? (count / total * 100).toInt()
                                      : 0;

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              opt['name'] as String? ??
                                                  'Option',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFFD81B8A),
                                                    Color(0xFFFF69B4),
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '$percentage% ($count)',
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Container(
                                            height: 10,
                                            decoration: BoxDecoration(
                                              color: AppTheme.borderColor,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: FractionallySizedBox(
                                              alignment: Alignment.centerLeft,
                                              widthFactor: percentage / 100,
                                              child: Container(
                                                decoration: const BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      Color(0xFFD81B8A),
                                                      Color(0xFFFF69B4),
                                                    ],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.only(
                                                    topLeft: Radius.circular(8),
                                                    bottomLeft:
                                                        Radius.circular(8),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                })
                              else if (!_hasVoted)
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _voteOptions
                                      .map((opt) => ElevatedButton(
                                            onPressed: () =>
                                                _vote(opt['id'] as String),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.white,
                                              foregroundColor:
                                                  const Color(0xFFD81B8A),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 12),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                side: const BorderSide(
                                                  color: Color(0xFFD81B8A),
                                                  width: 1.5,
                                                ),
                                              ),
                                              elevation: 0,
                                            ),
                                            child: Text(
                                              opt['name'] as String? ?? 'Vote',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ))
                                      .toList(),
                                ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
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
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.15),
                      const Color(0xFFD81B8A).withValues(alpha: 0.15),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: const Color(0xFFD81B8A), size: 16),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFD81B8A), size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        color: AppTheme.borderColor,
        child: const Center(
          child: Icon(Icons.home_outlined,
              size: 80, color: AppTheme.textSecondary),
        ),
      );
}

class _CurvedBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);

    final firstControlPoint = Offset(size.width / 4, size.height);
    final firstEndPoint = Offset(size.width / 2, size.height - 20);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 3 / 4, size.height - 40);
    final secondEndPoint = Offset(size.width, size.height - 20);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
