# Destiny – AI Oracle

> Ask the oracle. Your path awaits...

Destiny is a mystical, AI-powered "oracle" app built with Flutter. Ask any question about love, career or life, and the oracle answers in a short, poetic voice. It also keeps your question history, lets you save favorites, shares answers as image cards, and shows a "Question DNA" profile of the themes you ask about most.

<a href="https://play.google.com/store/apps/details?id=com.kaptan.destiny">
  <img alt="Get it on Google Play" height="60" src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png"/>
</a>

<!-- Screenshots: add 3-4 phone screenshots to docs/screenshots/ and uncomment
<p>
  <img src="docs/screenshots/ask.png" width="200"/>
  <img src="docs/screenshots/answer.png" width="200"/>
  <img src="docs/screenshots/dna.png" width="200"/>
  <img src="docs/screenshots/share.png" width="200"/>
</p>
-->

## Features

- **AI answers** – questions are answered by Google Gemini through a Firebase Cloud Function, so no API key lives in the app
- **Offline answer pool** – free users get curated answers without an AI call
- **Question DNA** – categorizes your questions and shows what you ask about most
- **History & favorites** – stored locally on the device
- **Share cards** – turns an answer into a styled image to share
- **Typewriter & glowing UI effects** – custom animated widgets
- **Daily notifications** – timezone-safe scheduled reminders
- **Premium** – subscriptions via RevenueCat, ads via Google AdMob

## Tech stack

| Area | Tools |
|---|---|
| App | Flutter / Dart |
| Backend | Firebase Cloud Functions (Node.js), Gemini API |
| Data | Cloud Firestore, SharedPreferences |
| Analytics & messaging | Firebase Analytics, Firebase Cloud Messaging |
| Monetization | RevenueCat, Google Mobile Ads |

## Project structure

```
lib/
  models/     data models (questions, answer categories)
  screens/    app screens (ask, answer, history, DNA, paywall, settings…)
  services/   AI, quota, history, ads, purchases, notifications, sharing
  widgets/    reusable UI (typewriter text, glowing border, share card…)
functions/    Firebase Cloud Function that calls Gemini
```

## Getting started

### Requirements
- Flutter SDK (3.x)
- A Firebase project (for Firestore, Analytics, Messaging and Functions)
- Node.js 20+ and the Firebase CLI (only if you deploy the backend)

### Run the app

```bash
git clone https://github.com/mmhmtkptn60-creator/destiny.git
cd destiny
cp .env.example .env          # the app loads .env at startup
flutter pub get
flutter run
```

To use your own Firebase project, run `flutterfire configure` and replace `android/app/google-services.json`.

### Deploy the backend (optional)

```bash
cd functions
npm install
firebase functions:secrets:set GEMINI_API_KEY
firebase deploy --only functions
```

Then point `_functionUrl` in `lib/services/ai_service.dart` to your function URL.

> The AdMob and RevenueCat IDs in this repo belong to the published app. Replace them with your own (or AdMob test IDs) if you build your own version.

## Contributing

Issues and pull requests are welcome! For bigger changes, please open an issue first to discuss what you'd like to change.

## License

Released under the [MIT License](LICENSE).
