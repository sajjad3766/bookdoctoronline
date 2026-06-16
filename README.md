# BookDoctor Online - Doctor Booking & Video Consultation App

A production-ready Flutter application clone of **Sehat Kahani**, featuring multi-role capabilities (Patient and Doctor panels). This project is built using Clean Architecture principles, Riverpod state management, Firebase backend services, Stripe Payment SDK, and Agora.io Real-time Communication (RTC) Video Consulting engine.

---

## Technical Stack & Packages
- **Frontend Framework**: Flutter (Null-Safe, Material 3)
- **State Management**: `flutter_riverpod` (2.5+)
- **Database & Services**: Firebase (Core, Auth, Cloud Firestore, Cloud Storage, Cloud Messaging)
- **Video Calling**: `agora_rtc_engine` (with token-server support)
- **Payments Gateway**: `flutter_stripe` (Sandbox mode configuration)
- **PDF Exporter**: `pdf` & `path_provider` (for digital prescriptions)

---

## Directory Structure
The files are arranged in a **Category-first / Clean Architecture** layout:
- `lib/models/`: Structuring data schemas for user profiles, doctors, and appointments.
- `lib/services/`: Direct integration layers for Stripe Payments, Agora Video Calls, FCM Notifications, and Firestore CRUD actions.
- `lib/providers/`: State management controllers handling user sessions, appointments search, and calling feeds.
- `lib/screens/`: Splitted into `auth/` (Login, OTP, Signup), `patient/` (Home, Book Slot, Pay, Call), and `doctor/` (Dashboard, Manage Slots, Rx Writer).
- `lib/widgets/`: Common UI widgets (cards, forms, indicators).
- `test/`: Component widget tests testing crucial validations.

---

## Setup & Integrations Guide

### 1. Firebase Backend Integration
1. Go to the [Firebase Console](https://console.firebase.google.com/) and create a new project.
2. Enable the following services:
   - **Authentication**: Enable Email/Password and Phone Auth providers.
   - **Cloud Firestore**: Enable Database in test mode.
   - **Cloud Storage**: Enable storage buckets.
   - **Cloud Messaging**: Enable Push Notifications.
3. Install the FlutterFire CLI tool and run:
   ```bash
   flutterfire configure
   ```
   This will link your active Firebase project and auto-generate `lib/firebase_options.dart`.
4. Alternatively, manually copy:
   - Android: `google-services.json` into `android/app/`
   - iOS: `GoogleService-Info.plist` into `ios/Runner/`

### 2. Stripe Payment Sheet Sandbox
1. Create a developer account at [Stripe Dashboard](https://dashboard.stripe.com/).
2. Locate your **Publishable Key** and **Secret Key** in testing mode.
3. Open `lib/constants/app_constants.dart` and populate:
   - `stripePublishableKey`: `"pk_test_..."`
   - `stripeSecretKey`: `"sk_test_..."`
4. Test payments using Stripe's standard sandbox credit card:
   - Card Number: `4242 4242 4242 4242`
   - Expiration: Any future date (e.g., `12/30`)
   - CVC: `123`
   - ZIP: `10001` or any value

### 3. Agora Video Consulting Integration
1. Create a developer account at [Agora Console](https://console.agora.io/).
2. Create a project and select **Testing Mode: APP ID** (Temporary Token) or **Security Mode: App ID + Certificate** (recommended for production).
3. Copy your **App ID** and paste it into `lib/constants/app_constants.dart`:
   - `agoraAppId`: `"YOUR_AGORA_APP_ID"`
4. In production, configure your Node.js or Firebase Cloud Function Token generator server and add the URL in `agoraTokenServerUrl` to secure connections.
5. If running on simulators without cameras, or if credentials are left blank, the app will automatically slide into **Consultation Simulation Mode** displaying animated mock streams so you can verify layout behaviors.

---

## Run and Test Guides

### Install Dependencies
Run the command below in your shell to fetch all packages:
```bash
flutter pub get
```

### Running the App
Deploy the app on your simulator or connected device:
```bash
flutter run
```

### Sandbox Developer Bypass Feature
When opening the login screen, we've integrated a **Developer Sandbox Bypass** banner at the bottom. Tapping **Mock Patient** or **Mock Doctor** will instantly authenticate you with mock profiles, enabling you to inspect panel designs immediately without completing phone numbers or email forms.

### Running Widget Tests
Run the test command below to verify core business logic:
```bash
flutter test
```
This tests:
- **Payment Before Call Rule**: Enforces that tapping "Start Call" without completing billing opens a warning sheet, whereas paid bookings trigger joins successfully.
- **Role Redirections**: Validates that logging in as doctor routes you to Doctor Dashboard vs Patient dashboard for patient logins.
