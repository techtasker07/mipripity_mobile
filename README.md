# Mipripity Mobile

Mipripity Mobile delivers the mobile experience for the Mipripity property marketplace and investment platform.

The application connects users to property listings, marketplace opportunities, investment features, payments, profile management, and real-time platform updates.

## Project Requirements

* Flutter SDK 3.0.0 or later
* Dart SDK 3.0.0 or later
* Android Studio
* Xcode for iOS builds
* Active Supabase project
* Configured Paystack account
* Android or iOS test device

## Project Setup

```bash
cd mipripity_mobile
flutter pub get
flutter run
```

Release mode:

```bash
flutter run --release
```

Available devices:

```bash
flutter devices
```

Device-specific launch:

```bash
flutter run -d <device-id>
```

## Environment Configuration

The `.env` file contains the Supabase and Paystack credentials.

```env
SUPABASE_URL=https://chotdmrutqiznkiwaaiy.supabase.co
SUPABASE_ANON_KEY=your_anon_key_here
PAYSTACK_PUBLIC_KEY=your_paystack_public_key
```

Sensitive credentials remain excluded from source control.

## Application Features

### Authentication

* User registration
* User login
* Password recovery
* Session management
* Authentication-state tracking
* Secure logout

### Properties

* Property listing display
* Property search
* Property filtering
* Property voting
* Property image galleries
* Property details
* Property location information
* Featured property display

### Marketplace

* Property purchases
* Property rentals
* Property leases
* Property bookings
* Marketplace listing details
* Listing categories
* Listing-type filtering

### User Account

* Profile creation
* Profile updates
* Account information management
* User activity tracking
* Authentication-linked records

### Payments

* Paystack payment processing
* Payment status tracking
* Transaction records
* Payment confirmation
* Payment callback handling

### Real-Time Features

* Supabase subscriptions
* Property updates
* Marketplace updates
* User activity updates
* Dynamic screen refresh

## Application Screens

### Splash Screen

* Application initialization
* Supabase startup
* Session validation
* Authentication routing

### Authentication Screens

* Login
* Registration
* Forgotten password

### Home Screen

* Featured properties
* Quick actions
* Marketplace access
* User shortcuts
* Platform highlights

### Properties Screen

* Property browsing
* Property voting
* Search controls
* Filtering controls
* Property navigation

### Marketplace Screen

* Buy listings
* Rent listings
* Lease listings
* Booking listings
* Listing details

### Property Details Screen

* Property description
* Property images
* Pricing information
* Location details
* Listing metadata
* User actions

### Profile Screen

* Personal details
* Account settings
* Profile updates
* User records

### Payment Screen

* Payment initiation
* Paystack checkout
* Transaction verification
* Payment completion

## Project Structure

```text
lib/
├── config/
│   └── theme.dart
├── models/
│   ├── user_model.dart
│   ├── property_model.dart
│   └── marketplace_listing.dart
├── providers/
│   ├── auth_provider.dart
│   ├── property_provider.dart
│   └── marketplace_provider.dart
├── screens/
│   ├── splash_screen.dart
│   ├── auth/
│   │   ├── login_screen.dart
│   │   ├── register_screen.dart
│   │   └── forgot_password_screen.dart
│   ├── home/
│   │   └── main_screen.dart
│   ├── properties/
│   │   ├── properties_screen.dart
│   │   └── property_details_screen.dart
│   ├── marketplace/
│   │   ├── marketplace_screen.dart
│   │   └── listing_details_screen.dart
│   └── profile/
│       └── profile_screen.dart
├── widgets/
│   ├── property_card.dart
│   ├── listing_card.dart
│   └── custom_button.dart
└── main.dart
```

## Folder Responsibilities

### `config`

* Theme configuration
* Colour definitions
* Typography settings
* Shared app configuration

### `models`

* User data structures
* Property data structures
* Marketplace data structures
* Supabase response mapping

### `providers`

* Authentication state
* Property state
* Marketplace state
* Loading states
* Error states
* Data refresh actions

### `screens`

* Feature pages
* Navigation flows
* User interactions
* Detail views

### `widgets`

* Reusable cards
* Shared buttons
* Loading components
* Common interface elements

### `main.dart`

* Flutter application startup
* Environment loading
* Supabase initialization
* Provider registration
* Theme application
* Main navigation entry

## Design System

### Colours

* Primary: `#2563EB`
* Secondary: `#10B981`
* Accent: `#F59E0B`
* Error: `#EF4444`
* Background: `#F9FAFB`
* Surface: `#FFFFFF`

### Typography

* Font family: Poppins
* Regular: 400
* Medium: 500
* Semi-bold: 600
* Bold: 700

### Interface Style

* Clean property-focused layouts
* Consistent spacing
* Reusable components
* Clear call-to-action buttons
* Mobile-friendly navigation
* Responsive content sections

## Supabase Integration

Mipripity Mobile shares its Supabase backend with the web platform.

### Required Tables

* `profiles`
* `properties`
* `marketplace_listings`
* `categories`
* `listing_types`
* `property_types`
* `votes`
* `payments`

### Supabase Services

* Authentication
* PostgreSQL database
* Real-time subscriptions
* Storage
* Row Level Security
* API access

### Data Access

* Supabase Flutter client
* Authenticated queries
* User-linked records
* Real-time listeners
* Secure database policies

## State Management

Provider handles the application state.

### Authentication Provider

* Registration
* Login
* Logout
* Session restoration
* User profile loading
* Authentication errors

### Property Provider

* Property retrieval
* Property search
* Property filtering
* Property voting
* Property refresh
* Property loading states

### Marketplace Provider

* Marketplace retrieval
* Listing filters
* Listing details
* Marketplace refresh
* Marketplace loading states

## Application Navigation

* Bottom navigation for main sections
* Stack navigation for detail screens
* Authentication-based routing
* Back navigation
* Splash-screen routing
* Persistent main-screen state

## Image Management

* Cached network images
* Supabase Storage URLs
* Loading placeholders
* Error fallback images
* Property image galleries
* Profile image display
* Image reuse through caching

## Location Features

* Device location access
* Property coordinates
* Google Maps integration
* Map-based property display
* Location permission handling

## Payment Integration

* Paystack public-key configuration
* WebView checkout
* Payment URL generation
* Transaction reference handling
* Payment verification
* Payment status updates
* Database payment records

## Dependencies

### Core

* `flutter`
* `supabase_flutter`
* `provider`

### User Interface

* `google_fonts`
* `cached_network_image`
* `shimmer`
* `flutter_spinkit`

### Utilities

* `flutter_dotenv`
* `shared_preferences`
* `intl`
* `url_launcher`

### Media and Location

* `image_picker`
* `geolocator`
* `google_maps_flutter`

### Payments and Networking

* `webview_flutter`
* `http`

## Testing

Full test execution:

```bash
flutter test
```

Coverage execution:

```bash
flutter test --coverage
```

### Test Coverage Areas

* Authentication
* Provider state
* Property loading
* Marketplace loading
* Navigation
* Payment flow
* Form validation
* Error handling
* Widget behaviour

## Android Build

APK build:

```bash
flutter build apk --release
```

App Bundle build:

```bash
flutter build appbundle --release
```

### Android Release Configuration

* Application ID
* Signing configuration
* Release keystore
* Internet permission
* Location permissions
* Paystack setup
* Supabase environment values
* App icon
* Splash screen
* Production version number

## iOS Build

```bash
flutter build ios --release
```

### iOS Release Configuration

* Bundle identifier
* Signing certificate
* Provisioning profile
* Location permissions
* Network permissions
* App icon
* Launch screen
* Supabase configuration
* Paystack configuration

## Development Commands

Dependency installation:

```bash
flutter pub get
```

Project cleanup:

```bash
flutter clean
```

Application launch:

```bash
flutter run
```

Flutter environment check:

```bash
flutter doctor
```

Static analysis:

```bash
flutter analyze
```

Code formatting:

```bash
dart format .
```

## Error Handling

### Supabase Errors

* Connection failure handling
* Authentication error display
* Database query error handling
* Storage access error handling
* Session expiration handling

### Build Errors

```bash
flutter clean
flutter pub get
flutter run
```

### Image Errors

* Invalid URL handling
* Storage permission checks
* Network failure fallback
* Missing image fallback

### Payment Errors

* Invalid payment URL handling
* Failed checkout handling
* Transaction cancellation
* Verification failure handling
* Payment status recovery

## Security

* Environment-based credentials
* Supabase Row Level Security
* User-specific data access
* Authenticated database actions
* Protected payment records
* Restricted storage access
* Production-safe error messages

## Performance

* Cached image loading
* Provider-based state separation
* Controlled real-time subscriptions
* Reusable widgets
* Loading placeholders
* Minimal screen rebuilds
* Subscription disposal
* Paginated data support

## Production Readiness

* Supabase production configuration
* Paystack production keys
* Android signing
* iOS signing
* Release application IDs
* Store-ready app icons
* Store-ready splash screens
* Error tracking
* Production database policies
* Payment verification
* Tested authentication flow
* Tested marketplace flow
* Tested property flow

## Licence

Proprietary software.

All rights reserved.

The source code, designs, assets, database structure, and related project materials remain restricted to authorised Mipripity use.

## Project Information

**Application:** Mipripity Mobile
**Framework:** Flutter
**Backend:** Supabase
**Payment Provider:** Paystack
**Version:** 1.0.0
**Last updated:** April 15, 2026
**Status:** Investor presentation build
