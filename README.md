# Auracity - Civic Monitoring Platform

A real-time civic monitoring platform. This Flutter app requires some backend infrastructure (Firebase) and Map services (Google Maps) to function fully.

## Setup Instructions

### 1. Firebase Setup

1. Go to the [Firebase Console](https://console.firebase.google.com/).
2. Click **Add Project** and name it "Auracity".
3. **Firestore Database**:
   - Navigate to **Firestore Database** and click **Create database**.
   - Start in **Test Mode** (for initial development) so your app can read/write data easily. Note: Remember to update security rules for production.
4. **Authentication**:
   - Navigate to **Authentication** -> **Sign-in method**.
   - Enable **Email/Password** and **Anonymous** sign-in options.
5. **Storage**:
   - Navigate to **Storage** and click **Get started**.
   - Start in **Test Mode** as well.
6. **Connect Flutter to Firebase**:
   - Install the Firebase CLI: `npm install -g firebase-tools`
   - Log in: `firebase login`
   - Run the setup at the root of your Flutter project: `dart pub global activate flutterfire_cli` followed by `flutterfire configure`. This will automatically generate your `firebase_options.dart` file in the `lib/` directory.

### 2. Google Maps Setup

1. Go to the [Google Cloud Console](https://console.cloud.google.com/).
2. Create a new project or select an existing one.
3. Enable the following APIs:
   - **Maps SDK for Android**
   - **Maps SDK for iOS**
4. Go to **Credentials**, click **Create Credentials** -> **API Key**.
5. Add the generated keys to your app:
   - **Android**: Open `android/app/src/main/AndroidManifest.xml` and add the following inside the `<application>` tag:
     ```xml
     <meta-data
         android:name="com.google.android.geo.API_KEY"
         android:value="YOUR_ANDROID_API_KEY_HERE"/>
     ```
   - **iOS**: Open `ios/Runner/AppDelegate.swift` and add `GMSServices.provideAPIKey("YOUR_IOS_API_KEY_HERE")` inside `didFinishLaunchingWithOptions`. Remember to `#import GoogleMaps`.

### 3. Google Gemini Setup (AI Issue Analysis)
1. Get a Gemini API Key from Google AI Studio.
2. We have temporarily added a placeholder inside the code `lib/services/ai_service.dart`. Replace `'YOUR_GEMINI_API_KEY'` with the actual API Key to enable AI sorting/filtering and image similarity matching.

### 4. Running the App
Once you have retrieved your API keys and generated the `firebase_options.dart` file via flutterfire CLI, simply run:
```bash
flutter run
```
