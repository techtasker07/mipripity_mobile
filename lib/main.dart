import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/property_provider.dart';
import 'providers/marketplace_provider.dart';
import 'providers/crowd_funding_provider.dart';
import 'providers/investment_provider.dart';
import 'providers/consultation_provider.dart';
import 'providers/verification_provider.dart';
import 'providers/ai_provider.dart';
import 'providers/co_living_provider.dart';
import 'providers/user_preference_provider.dart';
import 'providers/privacy_consent_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/wallet/balance_screen.dart';
import 'screens/wallet/recharge_screen.dart';
import 'screens/wallet/withdraw_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/assets/market_trends_screen.dart';

const _supabaseUrl = 'https://chotdmrutqiznkiwaaiy.supabase.co';
const _supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNob3RkbXJ1dHFpem5raXdhYWl5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTYzNjQ2ODMsImV4cCI6MjA3MTk0MDY4M30.cLmna7Ebj37LfAE3mxKntmzYprGjaF-Ahq-udtPbiJ4';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: _supabaseUrl,
    anonKey: _supabaseAnonKey,
  );

  runApp(const MipripityApp());
}

class MipripityApp extends StatelessWidget {
  const MipripityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PropertyProvider()),
        ChangeNotifierProvider(create: (_) => MarketplaceProvider()),
        ChangeNotifierProvider(create: (_) => CrowdFundingProvider()),
        ChangeNotifierProvider(create: (_) => InvestmentProvider()),
        ChangeNotifierProvider(create: (_) => ConsultationProvider()),
        ChangeNotifierProvider(create: (_) => VerificationProvider()),
        ChangeNotifierProvider(create: (_) => AIProvider()),
        ChangeNotifierProvider(create: (_) => CoLivingProvider()),
        ChangeNotifierProvider(create: (_) => UserPreferenceProvider()),
        ChangeNotifierProvider(create: (_) => PrivacyConsentProvider()),
      ],
      child: MaterialApp(
        title: 'Mipripity',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
        routes: {
          '/balance': (context) => const BalanceScreen(),
          '/recharge': (context) => const RechargeScreen(),
          '/withdraw': (context) => const WithdrawScreen(),
          '/profile': (context) => const ProfileScreen(),
        },
        onGenerateRoute: (settings) {
          final route = Uri.tryParse(settings.name ?? '');
          if (route?.path == '/market-trends') {
            return MaterialPageRoute(
              builder: (_) => MarketTrendsScreen(
                initialState: route?.queryParameters['state'],
                initialArea: route?.queryParameters['area'],
              ),
              settings: settings,
            );
          }
          return null;
        },
      ),
    );
  }
}
