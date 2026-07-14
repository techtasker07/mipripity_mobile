import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/user_preference.dart';

class PersonalizedSuggestions extends StatelessWidget {
  final UserPreference? preferences;
  final VoidCallback onInvestmentTap;
  final VoidCallback onMarketplaceTap;
  final VoidCallback onVerificationTap;
  final VoidCallback onConsultationTap;

  const PersonalizedSuggestions({
    super.key,
    this.preferences,
    required this.onInvestmentTap,
    required this.onMarketplaceTap,
    required this.onVerificationTap,
    required this.onConsultationTap,
  });

  List<Map<String, dynamic>> _generateSuggestions() {
    if (preferences == null) return [];

    final suggestions = <Map<String, dynamic>>[];
    final purposes = preferences!.purposes;
    final interests = preferences!.interests;

    // Investment suggestions
    if (purposes.contains('Investment opportunities')) {
      suggestions.add({
        'title': 'Explore Investment Plans',
        'description': 'Based on your interest in investments',
        'icon': Icons.trending_up,
        'color': AppTheme.primaryColor,
        'onTap': onInvestmentTap,
      });
    }

    // Buying suggestions
    if (purposes.contains('Looking to buy property')) {
      suggestions.add({
        'title': 'Browse Properties',
        'description': 'Find your perfect property',
        'icon': Icons.home_outlined,
        'color': AppTheme.secondaryColor,
        'onTap': onMarketplaceTap,
      });
    }

    // Selling suggestions
    if (purposes.contains('Looking to sell property')) {
      suggestions.add({
        'title': 'List Your Property',
        'description': 'Reach thousands of buyers',
        'icon': Icons.sell_outlined,
        'color': Colors.green,
        'onTap': onMarketplaceTap,
      });
    }

    // Verification suggestions
    if (purposes.contains('Property verification')) {
      suggestions.add({
        'title': 'Verify Properties',
        'description': 'Get expert verification',
        'icon': Icons.verified_outlined,
        'color': Colors.blue,
        'onTap': onVerificationTap,
      });
    }

    // Interest-based suggestions
    if (interests.contains('Crowdfunding projects')) {
      suggestions.add({
        'title': 'Crowd Funding',
        'description': 'Join community investments',
        'icon': Icons.groups_outlined,
        'color': Colors.orange,
        'onTap': onInvestmentTap,
      });
    }

    // Consultation for all users
    if (purposes.isNotEmpty) {
      suggestions.add({
        'title': 'Expert Consultation',
        'description': 'Get professional advice',
        'icon': Icons.support_agent_outlined,
        'color': Colors.purple,
        'onTap': onConsultationTap,
      });
    }

    return suggestions.take(3).toList(); // Show max 3 suggestions
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = _generateSuggestions();

    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Icon(Icons.lightbulb_outline, 
                color: AppTheme.primaryColor, 
                size: 18),
              SizedBox(width: 6),
              Text(
                'Suggested For You',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: suggestions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final suggestion = suggestions[index];
              return _SuggestionCard(
                title: suggestion['title'],
                description: suggestion['description'],
                icon: suggestion['icon'],
                color: suggestion['color'],
                onTap: suggestion['onTap'],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SuggestionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.1),
              color.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
