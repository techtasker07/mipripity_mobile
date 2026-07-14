class QuickActionSuggestion {
  final String title;
  final String query;
  final String icon;

  const QuickActionSuggestion({
    required this.title,
    required this.query,
    required this.icon,
  });

  static List<QuickActionSuggestion> getDefaultSuggestions() {
    return [
      const QuickActionSuggestion(
        title: 'List Property',
        query: 'How do I list my property on Mipripity?',
        icon: '🏠',
      ),
      const QuickActionSuggestion(
        title: 'Find Investments',
        query: 'Show me the best investment opportunities',
        icon: '💰',
      ),
      const QuickActionSuggestion(
        title: 'Verify Property',
        query: 'How does property verification work?',
        icon: '✅',
      ),
      const QuickActionSuggestion(
        title: 'Book Consultation',
        query: 'How can I book a property consultation?',
        icon: '🎯',
      ),
      const QuickActionSuggestion(
        title: 'Crowd Funding',
        query: 'Explain how crowd funding works',
        icon: '🤝',
      ),
      const QuickActionSuggestion(
        title: 'Calculate ROI',
        query: 'Help me calculate investment ROI',
        icon: '📊',
      ),
    ];
  }
}
