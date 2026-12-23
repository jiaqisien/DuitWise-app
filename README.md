# DuitWise

DuitWise is an integrated personal and shared finance management application. It was developed as a final year project to help Malaysian users manage personal transactions, budgets, recurring expenses and shared group expenses within one Android application.

The application also uses the Google Gemini API to support receipt information extraction and expense category suggestions. Users can review and edit all AI-generated information before saving it.

## Main Features

### Personal Finance Management

- Record income and expenses
- Scan receipts or enter receipt items manually
- Receive AI-assisted expense-category suggestions
- Manage recurring expenses
- Create and monitor budgets
- View personal financial reports
- View expenses related to a budget
- Receive budget and recurring-expense notifications

### Group Expense Management

- Create and archive expense groups
- Invite registered users through reusable invitation codes
- Add temporary guest participants
- Create and split group expenses
- Support equal, unequal and line-item splitting
- Allocate tax, service charges and discounts
- Track outstanding balances
- Record partial or complete settlements
- Synchronise eligible group shares with personal transaction records
- Receive notifications for group expenses, settlements and new members

## Technology Stack

- **Frontend:** Flutter and Dart
- **Authentication:** Firebase Authentication
- **Database:** Cloud Firestore
- **Backend:** Firebase Cloud Functions
- **Notifications:** Firebase Cloud Messaging
- **Artificial intelligence:** Google Gemini API
- **State management:** Riverpod
- **Navigation:** GoRouter

## System Architecture

DuitWise follows a layered application structure:

1. **Presentation layer** – Screens, forms and user-interface components
2. **Application layer** – Controllers, providers and use cases
3. **Domain layer** – Entities, business rules and repository interfaces
4. **Data layer** – Firebase data sources, repository implementations and mappers

Trusted operations that require server-side validation are handled through Firebase Cloud Functions. Firestore Security Rules protect direct database operations. Gemini API requests are also sent through Cloud Functions so that the Gemini API key is not stored in the Flutter application.

## AI-Assisted Processing

DuitWise supports two AI-assisted functions:

- Receipt information extraction
- Expense-category suggestion

The original receipt image is not permanently stored. The user must review and confirm the extracted information before the structured expense data is saved.

## User Evaluation

DuitWise was evaluated by 10 respondents through task-based user testing and a questionnaire.

| Evaluation metric | Result | Range |
|---|---:|---:|
| Mean ease-of-use rating | 4.48 | 1–5 |
| System Usability Scale score | 83.75 | 0–100 |
| Mean perceived-effectiveness rating | 4.60 | 1–5 |
| Mean user-satisfaction rating | 4.52 | 1–5 |

The results show that respondents generally found DuitWise easy to use, usable, effective and satisfactory.

## Requirements

Before running the project, install:

- Flutter SDK
- Android Studio or Visual Studio Code
- Node.js
- Firebase CLI
- An Android emulator or physical Android device
- FlutterFire CLI

A Firebase project on the Blaze plan and a valid Gemini API key are also required to deploy the backend functions.

## Project Setup

### 1. Clone the repository

```bash
git clone https://github.com/YOUR-ACTUAL-USERNAME/duitwise-finance-app.git
cd duitwise-finance-app
```

### 2. Install Flutter dependencies

```bash
flutter pub get
```

### 3. Configure Firebase

Connect the application to your own Firebase project:

```bash
flutterfire configure
```

Enable these Firebase services:

- Firebase Authentication
- Cloud Firestore
- Cloud Functions
- Firebase Cloud Messaging
- Secret Manager

### 4. Configure the Gemini API key

Store the key using Firebase Secret Manager:

```bash
firebase functions:secrets:set GEMINI_API_KEY
```

Do not place the Gemini API key directly inside the source code.

### 5. Install and build Cloud Functions

```bash
cd functions
npm install
npm run lint
npm run build
cd ..
```

### 6. Deploy Firebase resources

```bash
firebase deploy --only firestore:rules
firebase deploy --only firestore:indexes
firebase deploy --only functions
```

### 7. Run the application

```bash
flutter run
```

## Testing

Run the Flutter tests:

```bash
flutter test
```

Check the Cloud Functions:

```bash
cd functions
npm run lint
npm run build
```

## Current Limitations

- The application was developed and tested mainly on Android.
- The application currently supports MYR only.
- A group expense can have only one payer.
- Group financial reports are not currently available.
- Financial reports cannot be exported as PDF or CSV.
- Recurring expenses do not ask users to confirm payment and create a personal record.
- The application does not integrate with banks, e-wallets or payment gateways.
- Authentication, synchronisation, AI processing and push notifications require an internet connection.

## Privacy and Security

DuitWise uses Firebase Authentication and Firestore Security Rules to protect user data. Trusted multi-user operations are validated through Cloud Functions. API keys and other credentials must not be committed to this repository.

This repository should not contain real user-testing responses, passwords, service-account credentials or financial information.

## Academic Project

DuitWise was developed as a final-year academic project. This repository is provided for project demonstration and assessment purposes.

## Author

**Sien Jia Qi**  
**24004020**  
**Sunway University**

## Acknowledgements

Special thanks to the project supervisor and user testing participants for their guidance, feedback and support throughout the development and evaluation of DuitWise.
