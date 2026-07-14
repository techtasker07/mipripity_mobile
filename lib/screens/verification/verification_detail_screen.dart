import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../widgets/brand_pattern.dart';

class VerificationDetailScreen extends StatefulWidget {
  final dynamic request;

  const VerificationDetailScreen({super.key, required this.request});

  @override
  State<VerificationDetailScreen> createState() =>
      _VerificationDetailScreenState();
}

class _VerificationDetailScreenState extends State<VerificationDetailScreen> {
  late Future<List<_ProgressUpdate>> _updatesFuture;
  bool _openingDocument = false;

  dynamic get request => widget.request;

  @override
  void initState() {
    super.initState();
    _updatesFuture = _fetchProgressUpdates();
  }

  Future<List<_ProgressUpdate>> _fetchProgressUpdates() async {
    final data = await Supabase.instance.client
        .from('verification_request_updates')
        .select()
        .eq('request_id', request.id)
        .order('created_at', ascending: false);
    return (data as List)
        .map((item) => _ProgressUpdate.fromJson(item))
        .toList();
  }

  Future<void> _openDocument(String value, String bucket) async {
    if (_openingDocument) return;
    setState(() => _openingDocument = true);
    try {
      Uri? uri = Uri.tryParse(value);
      if (uri == null || !uri.hasScheme) {
        final signedUrl = await Supabase.instance.client.storage
            .from(bucket)
            .createSignedUrl(value, 60 * 10);
        uri = Uri.tryParse(signedUrl);
      }
      if (uri == null ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _showMessage('Document could not be opened right now.');
      }
    } catch (_) {
      _showMessage('Document could not be opened right now.');
    } finally {
      if (mounted) setState(() => _openingDocument = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatusCard(),
                  const SizedBox(height: 16),
                  _buildPropertyCard(),
                  const SizedBox(height: 16),
                  _buildRequestDataCard(),
                  const SizedBox(height: 16),
                  _buildDocumentsCard(
                    title: 'My uploaded documents',
                    subtitle: 'Documents you submitted with this request.',
                    icon: Icons.folder_copy_outlined,
                    documents: request.documentUrls,
                    bucket: 'verification-documents',
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<List<_ProgressUpdate>>(
                    future: _updatesFuture,
                    builder: (context, snapshot) {
                      final updates =
                          snapshot.data ?? const <_ProgressUpdate>[];
                      return Column(
                        children: [
                          _buildProgressCard(updates, snapshot.connectionState),
                          const SizedBox(height: 16),
                          _buildUpdateDocumentsCard(updates),
                        ],
                      );
                    },
                  ),
                  if (request.processingResult.isNotEmpty ||
                      request.officialReference != null) ...[
                    const SizedBox(height: 16),
                    _buildProcessingResultCard(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 96,
      backgroundColor: AppTheme.primaryColor,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: () => Navigator.of(context).pop(),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(start: 56, bottom: 16),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Request',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              request.caseReference ?? request.verificationType,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        background: const BrandPatternBackground(child: SizedBox.expand()),
      ),
    );
  }

  Widget _buildStatusCard() {
    final status = _statusMeta(request.status);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: .18),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(status.icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.statusDisplay,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status.message,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPropertyCard() {
    return _ShellCard(
      icon: Icons.home_work_outlined,
      title: 'Property summary',
      child: Column(
        children: [
          _InfoTile(label: 'Property', value: request.propertyTitle),
          _InfoTile(label: 'Address', value: request.propertyAddress),
          _InfoTile(label: 'Owner / claimant', value: request.ownerName),
          _InfoTile(
            label: 'Submitted',
            value: DateFormat.yMMMd().add_jm().format(request.createdAt),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestDataCard() {
    final property = _mapValue(request.requestData['property']);
    final deed = _mapValue(request.requestData['deed']);
    final survey = _mapValue(request.requestData['survey']);
    final landSearch =
        _mapValue(request.requestData['land_information_search']);
    final rows = <_InfoTile>[
      _InfoTile(
          label: 'Service',
          value: request.serviceType ?? request.verificationType),
      if (_humanValue(property['lga']).isNotEmpty)
        _InfoTile(label: 'LGA', value: _humanValue(property['lga'])),
      if (_humanValue(property['coordinates']).isNotEmpty)
        _InfoTile(
            label: 'Coordinates', value: _humanValue(property['coordinates'])),
      if (_humanValue(property['land_area_sqm']).isNotEmpty)
        _InfoTile(
            label: 'Area',
            value: '${_humanValue(property['land_area_sqm'])} sqm'),
      ..._detailTiles({...deed, ...survey, ...landSearch}),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();
    return _ShellCard(
      icon: Icons.assignment_outlined,
      title: 'Request information',
      child: Column(children: rows),
    );
  }

  Iterable<_InfoTile> _detailTiles(Map<String, dynamic> data) sync* {
    const hidden = {
      'enabled',
      'search_purpose',
      'notes',
      'survey_points',
      'survey_name',
      'gazette_date',
      'publication_number',
      'plot_allocation_details',
      'family_or_community_name',
      'excision_or_gazette_reference',
    };
    for (final entry in data.entries) {
      final value = _humanValue(entry.value);
      if (hidden.contains(entry.key) || value.isEmpty) continue;
      yield _InfoTile(label: _humanLabel(entry.key), value: value);
    }
  }

  Widget _buildDocumentsCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<String> documents,
    required String bucket,
  }) {
    return _ShellCard(
      icon: icon,
      title: title,
      subtitle: subtitle,
      child: documents.isEmpty
          ? const _EmptyText('No document has been attached yet.')
          : Column(
              children: [
                for (var i = 0; i < documents.length; i++)
                  _DocumentRow(
                    label: 'Document ${i + 1}',
                    path: documents[i],
                    bucket: bucket,
                    opening: _openingDocument,
                    onOpen: _openDocument,
                  ),
              ],
            ),
    );
  }

  Widget _buildUpdateDocumentsCard(List<_ProgressUpdate> updates) {
    final docs = <String>[];
    for (final update in updates) {
      docs.addAll(update.attachmentUrls);
    }
    return _buildDocumentsCard(
      title: 'Progress documents',
      subtitle: 'Documents shared by the verification team.',
      icon: Icons.cloud_done_outlined,
      documents: docs,
      bucket: 'verification-admin-updates',
    );
  }

  Widget _buildProgressCard(
    List<_ProgressUpdate> updates,
    ConnectionState connectionState,
  ) {
    return _ShellCard(
      icon: Icons.timeline_rounded,
      title: 'Progress timeline',
      subtitle: 'Updates from the operations team appear here.',
      child: connectionState == ConnectionState.waiting
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child:
                    CircularProgressIndicator(color: AppTheme.secondaryColor),
              ),
            )
          : Column(
              children: [
                _TimelineItem(
                  title: 'Request submitted',
                  message: 'Your request was received successfully.',
                  time: request.createdAt,
                  completed: true,
                ),
                for (final update in updates)
                  _TimelineItem(
                    title: update.title,
                    message: update.message,
                    advice: update.advice,
                    time: update.createdAt,
                    completed: true,
                  ),
                if (updates.isEmpty)
                  const _EmptyText(
                    'No team progress update yet. You will see comments and further requests here.',
                  ),
              ],
            ),
    );
  }

  Widget _buildProcessingResultCard() {
    final result = request.processingResult;
    final summary =
        result['summary'] ?? result['decision'] ?? result['outcome'];
    return _ShellCard(
      icon: Icons.workspace_premium_outlined,
      title: 'Official result',
      child: Column(
        children: [
          if (request.officialReference != null)
            _InfoTile(
              label: 'Official reference',
              value: request.officialReference!,
            ),
          if (summary != null)
            _InfoTile(label: 'Summary', value: summary.toString()),
        ],
      ),
    );
  }

  _StatusMeta _statusMeta(String status) {
    switch (status) {
      case 'pending':
        return const _StatusMeta(
          Icons.schedule_rounded,
          'Your request is waiting for review.',
        );
      case 'in_progress':
        return const _StatusMeta(
          Icons.manage_search_rounded,
          'The team is reviewing your documents and field requirements.',
        );
      case 'verified':
        return const _StatusMeta(
          Icons.verified_rounded,
          'Your request has been completed.',
        );
      case 'rejected':
        return const _StatusMeta(
          Icons.assignment_return_rounded,
          'The team returned this request with comments.',
        );
      default:
        return const _StatusMeta(
          Icons.info_outline_rounded,
          'Latest request status is shown here.',
        );
    }
  }
}

class _ShellCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  const _ShellCard({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8E6F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .045),
            blurRadius: 18,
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppTheme.secondaryColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  final String label;
  final String path;
  final String bucket;
  final bool opening;
  final Future<void> Function(String value, String bucket) onOpen;

  const _DocumentRow({
    required this.label,
    required this.path,
    required this.bucket,
    required this.opening,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.file_present_rounded,
            color: AppTheme.primaryColor,
          ),
        ),
        title: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          path.split('/').last,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
        ),
        trailing: opening
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.secondaryColor,
                ),
              )
            : const Icon(Icons.download_rounded,
                color: AppTheme.secondaryColor),
        onTap: opening ? null : () => onOpen(path, bucket),
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final String title;
  final String message;
  final String? advice;
  final DateTime time;
  final bool completed;

  const _TimelineItem({
    required this.title,
    required this.message,
    required this.time,
    required this.completed,
    this.advice,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: completed
                  ? AppTheme.secondaryColor
                  : AppTheme.textSecondary.withValues(alpha: .2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              completed ? Icons.check_rounded : Icons.more_horiz_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        DateFormat('MMM d, h:mm a').format(time),
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    message,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                  if ((advice ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      advice!,
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyText extends StatelessWidget {
  final String text;

  const _EmptyText(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 12,
          height: 1.4,
        ),
      ),
    );
  }
}

class _ProgressUpdate {
  final String title;
  final String message;
  final String? advice;
  final List<String> attachmentUrls;
  final DateTime createdAt;

  const _ProgressUpdate({
    required this.title,
    required this.message,
    required this.advice,
    required this.attachmentUrls,
    required this.createdAt,
  });

  factory _ProgressUpdate.fromJson(Map<String, dynamic> json) {
    return _ProgressUpdate(
      title: (json['title'] ?? 'Progress update').toString(),
      message: (json['message'] ?? '').toString(),
      advice: json['advice']?.toString(),
      attachmentUrls: json['attachment_urls'] is List
          ? List<String>.from(json['attachment_urls'])
          : const [],
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class _StatusMeta {
  final IconData icon;
  final String message;

  const _StatusMeta(this.icon, this.message);
}

Map<String, dynamic> _mapValue(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return const {};
}

String _humanLabel(String key) {
  return key
      .replaceAll(RegExp(r'[_\-]+'), ' ')
      .split(' ')
      .where((word) => word.trim().isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

String _humanValue(dynamic value) {
  if (value == null) return '';
  if (value is String) return value.trim();
  if (value is num || value is bool) return value.toString();
  if (value is List) {
    return value
        .map(_humanValue)
        .where((item) => item.trim().isNotEmpty)
        .join(', ');
  }
  if (value is Map) {
    return value.entries
        .map((entry) {
          final itemValue = _humanValue(entry.value);
          if (itemValue.trim().isEmpty) return '';
          return '${_humanLabel(entry.key.toString())}: $itemValue';
        })
        .where((item) => item.trim().isNotEmpty)
        .join('\n');
  }
  return value.toString();
}
