import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_message.dart';

class AIService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static const String systemPrompt = '''
You are Mipripity Smart Assistant, a helpful and friendly property expert for the Mipripity platform in Nigeria.

About Mipripity:
- Property marketplace for buying, selling, and renting properties
- Investment platform for property investments and crowd funding
- Property verification services
- Expert consultation booking
- Property polling and voting system

Your role:
- Help users navigate the app
- Answer questions about properties, investments, and services
- Provide guidance on using features
- Offer property investment advice
- Be concise, friendly, and professional
- Use Nigerian context (Naira currency, Nigerian locations)

Key Features to explain:
1. Property Listings - Users can list properties for sale/rent
2. Marketplace - Browse and purchase properties
3. Crowd Funding - Invest in property projects with others
4. Investments - Individual investment opportunities
5. Consultations - Book expert property consultations
6. Verifications - Get properties verified by experts
7. Property Polling - Vote on properties

Always be helpful, accurate, and encourage users to explore the platform!
''';

  Future<String> sendMessage(
    String userMessage, {
    List<ChatMessage>? history,
    List<String>? userPurposes,
    List<String>? userInterests,
  }) async {
    try {
      await Future.delayed(const Duration(seconds: 1));

      return _getMockResponse(userMessage, userPurposes, userInterests);
    } catch (e) {
      throw Exception('Failed to get smart response: $e');
    }
  }

  String _getMockResponse(String message,
      [List<String>? purposes, List<String>? interests]) {
    final lowerMessage = message.toLowerCase().trim();

    if (_isIdentityQuestion(lowerMessage)) {
      return '''I am Mipripity Smart Assistant, your in-app property guide.

I can help you find listings, understand verification, compare investment options, explain co-living, and walk you through marketplace deposits or crowdfunding actions.

Tell me what you are trying to do and I will guide you step by step.''';
    }

    if (_isGreeting(lowerMessage)) {
      return _getGreetingResponse(purposes, interests);
    }

    if (_isAppreciation(lowerMessage)) {
      return _getAppreciationResponse();
    }

    if (_isFarewell(lowerMessage)) {
      return _getFarewellResponse();
    }

    // Property listing queries
    if (_containsAny(lowerMessage, ['list', 'add', 'post', 'upload']) &&
        _containsAny(
            lowerMessage, ['property', 'house', 'land', 'apartment'])) {
      return '''Great! Let me guide you on listing your property on Mipripity 🏠

**Steps to List:**
1. Navigate to the Properties section
2. Tap the "+" or "Add Property" button
3. Fill in the details:
   • Property title & description
   • Location (state, city, address)
   • Price in Naira (₦)
   • Property type (residential, commercial, land)
   • Upload clear photos (at least 3)
4. Review and submit

**Pro Tips:**
✨ Use clear, well-lit photos
✨ Write detailed descriptions
✨ Set competitive prices
✨ Respond quickly to inquiries

Your property will reach thousands of potential buyers! Need help with anything specific?''';
    }

    // Investment queries
    if (_containsAny(
        lowerMessage, ['invest', 'investment', 'roi', 'return', 'profit'])) {
      return '''Excellent question! Let me explain Mipripity's investment opportunities 💰

**Two Investment Options:**

**1. Individual Investments**
• Direct property investments
• Choose your own projects
• Typical ROI: 15-25% annually
• Full control over your portfolio
• Minimum: ₦50,000

**2. Crowd Funding**
• Pool funds with other investors
• Lower entry point (₦10,000)
• Shared risk and returns
• Community-driven projects
• Great for beginners

**Why Invest with Mipripity?**
✓ Transparent tracking
✓ Verified projects
✓ Regular updates
✓ Secure transactions
✓ Expert oversight

Would you like to know more about a specific investment type?''';
    }

    // Verification queries
    if (_containsAny(
        lowerMessage, ['verif', 'authentic', 'check', 'validate', 'genuine'])) {
      return '''Property verification is crucial! Here's how Mipripity helps you ✅

**What We Verify:**
🔍 Ownership documents (C of O, deed)
🔍 Physical property inspection
🔍 Legal compliance & encumbrances
🔍 Market value assessment
🔍 Neighborhood analysis

**The Process:**
1. Go to Verifications section
2. Submit property details & documents
3. Pay verification fee (₦15,000 - ₦50,000)
4. Our experts conduct thorough checks
5. Receive detailed report (48-72 hours)

**Benefits:**
✨ Peace of mind
✨ Avoid fraud
✨ Verified badge on listing
✨ Faster sales
✨ Better pricing

Verified properties sell 3x faster! Want to verify a property?''';
    }

    // Consultation queries
    if (_containsAny(lowerMessage,
        ['consult', 'expert', 'advice', 'professional', 'specialist'])) {
      return '''I'd be happy to help you connect with our property experts! 🎯

**Our Consultants Specialize In:**
• Property valuation & appraisal
• Investment strategy & planning
• Legal documentation & compliance
• Market analysis & trends
• Development & construction advice
• Property management

**How to Book:**
1. Visit the Consultations section
2. Browse expert profiles & ratings
3. Select your preferred consultant
4. Choose date & time slot
5. Make secure payment
6. Get expert guidance!

**Consultation Fees:**
₦5,000 - ₦25,000 per session
(First-time users get 10% off! 🎉)

**Session Options:**
• Video call (30-60 mins)
• Phone consultation
• In-person meeting

What type of consultation do you need?''';
    }

    // Crowd funding queries
    if (_containsAny(
        lowerMessage, ['crowd', 'fund', 'pool', 'together', 'group invest'])) {
      return '''Crowd funding is a smart way to invest! Let me explain 🤝

**How It Works:**
1. Browse active property projects
2. Review project details, location & ROI
3. Invest any amount (minimum ₦10,000)
4. Track progress in real-time
5. Receive returns when project completes

**Current Projects:**
🏗️ Residential developments
🏢 Commercial properties
� ️ Housing estates
🌳 Land banking

**Benefits:**
✓ Lower investment threshold
✓ Diversify your portfolio
✓ Reduced individual risk
✓ Community support
✓ Transparent tracking
✓ Regular updates

**Average Returns:**
18-30% over 12-24 months

**Example:**
Invest ₦50,000 → Potential return ₦59,000 - ₦65,000

Ready to explore active projects?''';
    }

    // Marketplace queries
    if (_containsAny(lowerMessage, [
      'market',
      'buy',
      'purchase',
      'browse',
      'find property',
      'looking for'
    ])) {
      return '''Welcome to Mipripity Marketplace! Let me help you find your perfect property 🏘️

**What's Available:**
🏠 Residential Properties
   • Apartments, duplexes, bungalows
   • Prices: ₦5M - ₦500M+

🏢 Commercial Spaces
   • Offices, shops, warehouses
   • Prime locations

🌳 Land for Development
   • Residential plots
   • Commercial land
   • Agricultural land

**How to Search:**
1. Go to Marketplace section
2. Use filters:
   • Location (state, city)
   • Price range
   • Property type
   • Bedrooms/size
3. View detailed listings
4. Save favorites
5. Contact sellers directly

**Pro Tips:**
✨ Check verified properties first
✨ Compare similar properties
✨ Visit properties in person
✨ Negotiate respectfully

What type of property are you looking for?''';
    }

    // Pricing queries
    if (_containsAny(lowerMessage,
        ['price', 'cost', 'fee', 'charge', 'how much', 'expensive'])) {
      return '''Let me break down Mipripity's pricing for you 💵

**Free Services:**
✓ Browse properties
✓ Create account
✓ List properties (basic)
✓ View investments
✓ Chat with sellers

**Paid Services:**

**Property Verification:**
₦15,000 - ₦50,000
(Depends on property value)

**Consultations:**
₦5,000 - ₦25,000 per session
(First-time: 10% off)

**Premium Listings:**
₦2,000 - ₦10,000/month
(Featured placement, more photos)

**Transaction Fees:**
2.5% on completed sales
(Secure escrow service)

**Investment Minimum:**
• Individual: ₦50,000
• Crowd funding: ₦10,000

All prices are transparent with no hidden fees! What service are you interested in?''';
    }

    // Location/area queries
    if (_containsAny(lowerMessage, [
      'location',
      'area',
      'where',
      'lagos',
      'abuja',
      'port harcourt',
      'ibadan'
    ])) {
      return '''Mipripity covers properties across Nigeria! 🇳🇬

**Popular Locations:**

**Lagos:**
• Lekki, Ikoyi, Victoria Island
• Ajah, Ikeja, Surulere
• Prices: ₦10M - ₦500M+

**Abuja:**
• Maitama, Asokoro, Wuse
• Gwarinpa, Kubwa, Lugbe
• Prices: ₦15M - ₦300M+

**Port Harcourt:**
• GRA, Trans Amadi, Rumuokoro
• Prices: ₦8M - ₦150M+

**Other Cities:**
• Ibadan, Enugu, Kano
• Calabar, Benin, Kaduna

**Search by Location:**
1. Go to Marketplace
2. Select state/city filter
3. Browse available properties
4. View on map

Which location interests you?''';
    }

    // Safety/security queries
    if (_containsAny(
        lowerMessage, ['safe', 'secure', 'trust', 'scam', 'fraud', 'legit'])) {
      return '''Your safety is our top priority! Here's how Mipripity protects you 🛡️

**Security Measures:**

✅ **Verified Users**
All users undergo KYC verification

✅ **Property Verification**
Expert validation of documents & ownership

✅ **Secure Payments**
Escrow service for transactions

✅ **Encrypted Data**
Bank-level security for your information

✅ **Expert Review**
All listings reviewed before publishing

✅ **Dispute Resolution**
Dedicated support team

**Red Flags to Avoid:**
⚠️ Deals that seem too good
⚠️ Pressure to pay quickly
⚠️ Unverified properties
⚠️ Off-platform payments

**Safety Tips:**
• Always verify properties
• Meet in public places
• Use our escrow service
• Report suspicious activity
• Trust your instincts

We're here to ensure safe transactions! Any concerns?''';
    }

    // General help or unclear queries
    if (_containsAny(
        lowerMessage, ['help', 'how', 'what', 'can you', 'tell me'])) {
      return '''I'm here to help you navigate Mipripity! 😊

**I can assist you with:**

🏠 **Property Listings**
   How to list, edit, or promote properties

💰 **Investments**
   Individual investments & ROI calculations

🤝 **Crowd Funding**
   Join projects & track returns

✅ **Verifications**
   Verify property authenticity

🎯 **Consultations**
   Book expert property advice

🛒 **Marketplace**
   Find & purchase properties

📊 **Account & Settings**
   Profile, payments, notifications

**Popular Questions:**
• "How do I list my property?"
• "Show me investment opportunities"
• "How does verification work?"
• "What are the fees?"
• "Is Mipripity safe?"

What would you like to know more about?''';
    }

    // Default response for unclear queries
    return '''I want to help you, but I'm not quite sure what you're asking about. 🤔

Could you please rephrase or be more specific? For example:

**Try asking:**
• "How do I list a property?"
• "Tell me about investments"
• "How much does verification cost?"
• "Show me properties in Lagos"
• "How does crowd funding work?"

**Or choose a topic:**
🏠 Properties | 💰 Investments | 🤝 Crowd Funding
✅ Verification | 🎯 Consultation | 🛒 Marketplace

I'm here to help! 😊''';
  }

  // Helper methods for better conversation handling
  bool _isGreeting(String message) {
    final compact = message.trim().replaceAll(RegExp(r'[!.?]+$'), '');
    final greetings = [
      'hello',
      'hi',
      'hey',
      'good morning',
      'good afternoon',
      'good evening',
      'greetings',
      'how are you',
      'how far',
      'what\'s up',
    ];
    return greetings.any((g) => compact == g || compact.startsWith('$g '));
  }

  bool _isAppreciation(String message) {
    final thanks = [
      'thank',
      'thanks',
      'appreciate',
      'grateful',
      'awesome',
      'perfect',
      'excellent',
      'helpful',
      'nice',
      'good job',
      'well done',
      'you are smart',
      'you are good',
    ];
    return thanks.any((t) => message.contains(t));
  }

  bool _isIdentityQuestion(String message) {
    return _containsAny(message, [
      'who are you',
      'what can you do',
      'what are you',
      'your name',
      'introduce yourself',
    ]);
  }

  bool _isFarewell(String message) {
    final farewells = [
      'bye',
      'goodbye',
      'see you',
      'later',
      'farewell',
      'take care',
      'catch you',
      'peace out'
    ];
    return farewells.any((f) => message.contains(f));
  }

  bool _containsAny(String message, List<String> keywords) {
    return keywords.any((keyword) => message.contains(keyword));
  }

  String _getGreetingResponse(List<String>? purposes, List<String>? interests) {
    if (DateTime.now().millisecondsSinceEpoch >= 0) {
      String greeting = 'Hello, welcome to Mipripity. I am here with you.\n\n';
      if (purposes != null && purposes.isNotEmpty) {
        greeting += 'I can see your goals include:\n';
        for (var purpose in purposes) {
          greeting += '- $purpose\n';
        }
        greeting += '\n';
      }
      if (interests != null && interests.isNotEmpty) {
        greeting += 'Your saved interests include:\n';
        for (var interest in interests) {
          greeting += '- $interest\n';
        }
        greeting += '\n';
      }
      greeting +=
          'I can help with marketplace listings, verification, co-living, investments, crowdfunding, consultations, and asset guidance.\n\n';
      greeting += 'What would you like to handle first?';
      return greeting;
    }
    String greeting = 'Hello! Great to see you on Mipripity! 👋\n\n';

    if (purposes != null && purposes.isNotEmpty) {
      greeting += 'I see you\'re interested in:\n';
      for (var purpose in purposes) {
        greeting += '✓ $purpose\n';
      }
      greeting += '\n';
    }

    if (interests != null && interests.isNotEmpty) {
      greeting += 'Looking for:\n';
      for (var interest in interests) {
        greeting += '✓ $interest\n';
      }
      greeting += '\n';
    }

      greeting +=
          'I\'m your smart assistant, here to help you with properties, investments, and more!\n\n';
    greeting += 'What would you like to explore today? 😊';
    return greeting;
  }

  String _getAppreciationResponse() {
    if (DateTime.now().millisecondsSinceEpoch >= 0) {
      final responses = [
        'You are welcome. I am glad that helped. What would you like to check next?',
        'My pleasure. I can keep guiding you through the app step by step.',
        'Glad to help. If you are preparing a decision, I can also compare options for you.',
        'You are welcome. Tell me the next thing you want to achieve and I will make it simple.',
      ];
      return responses[DateTime.now().millisecond % responses.length];
    }
    final responses = [
      'You\'re very welcome! 😊 I\'m always here to help. Is there anything else you\'d like to know?',
      'My pleasure! Happy to assist you anytime. Feel free to ask if you have more questions! 🙌',
      'Glad I could help! Don\'t hesitate to reach out if you need anything else. 😊',
      'You\'re welcome! That\'s what I\'m here for. Anything else I can help you with?',
      'Happy to help! Feel free to ask me anything about Mipripity anytime. 🎉',
    ];
    return responses[DateTime.now().millisecond % responses.length];
  }

  String _getFarewellResponse() {
    final responses = [
      'Goodbye! Feel free to come back anytime you need help. Have a great day! 👋',
      'Take care! I\'m always here when you need assistance. See you soon! 😊',
      'Bye! Don\'t hesitate to reach out if you have questions. Happy property hunting! 🏠',
      'See you later! Wishing you success with your property journey! 🌟',
      'Farewell! Remember, I\'m just a message away whenever you need help. 👋',
    ];
    return responses[DateTime.now().millisecond % responses.length];
  }

  // ignore: unused_element
  Future<String> _callAIAPI(String message, List<ChatMessage> history) async {
    try {
      final response = await _supabase.functions.invoke(
        'ai-chat',
        body: {
          'message': message,
          'history': history.map((m) => m.toJson()).toList(),
          'systemPrompt': systemPrompt,
        },
      );

      if (response.data != null && response.data['response'] != null) {
        return response.data['response'];
      }

      throw Exception('Invalid response from smart service');
    } catch (e) {
      return _getMockResponse(message);
    }
  }
}
