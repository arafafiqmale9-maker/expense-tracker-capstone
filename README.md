# SpendWise — Mobile Money Expense Tracker

**Mobile App Development Capstone | 2026**

SpendWise is a Flutter-based expense tracking application designed to help university students in Uganda manage their daily spending in Ugandan Shillings (UGX).

The system combines a Flutter mobile application, a FastAPI REST backend, and a relational database to provide expense tracking, monthly budgeting, spending summaries, and secure user accounts.

## Project Team

| Name           | Responsibility               |
| -------------- | ---------------------------- |
| Male Arafat    | Flutter Lead                 |
| Juuko Ryan     | Backend Lead                 |
| Sumaya Nabirye | Analyst and Integration Lead |

## Problem Statement

University students frequently spend money on food, transport, airtime, internet data, accommodation, and other daily needs using MTN Mobile Money, Airtel Money, and cash.

Although mobile money transaction records show payments, they do not automatically categorize expenses or help students monitor their monthly budgets.

SpendWise addresses this problem by allowing students to record expenses, organize spending by category and payment account, and monitor their financial activity.

## Implemented Features

### Authentication and User Accounts

- User registration and login
- Token-based authentication
- Password recovery and password change
- User profile viewing and editing
- Secure logout
- User-specific data access

### Expense Management

- Add expenses with an amount, category, account, date, and description
- View expense history
- Search and review recorded expenses
- Edit and delete expenses
- Support for MTN MoMo, Airtel Money, and Cash accounts

### Budget Management

- Set monthly budgets in UGX
- Select a budget month and year
- Update and delete existing budgets
- View spending progress and remaining budget

### Dashboard and Reports

- Dashboard showing spending information
- Recent expense records
- Spending summaries by category
- Reports and financial insights
- Notifications screen

## Implemented Application Screenshots

The following screenshots show the developed SpendWise application.

| Login | Registration | Dashboard |
| ----- | ------------ | --------- |
|       |              |           |

| Add Expense | History | Budget |
| ----------- | ------- | ------ |
|             |         |        |

| Notifications | Profile | Password Recovery |
| ------------- | ------- | ----------------- |
|               |         |                   |

Additional implemented functionality includes password changes, profile editing, and expense reporting.

## Original UI Designs (Figma)

The project began with seven planned application screens. These designs are retained to demonstrate the system's original user interface planning.

| Screen       | Original Design                           |
| ------------ | ----------------------------------------- |
| Login        | [View Design](app/design/login.png)       |
| Registration | [View Design](app/design/register.png)    |
| Dashboard    | [View Design](app/design/dashboard.png)   |
| Add Expense  | [View Design](app/design/add-expense.png) |
| History      | [View Design](app/design/history.png)     |
| Summary      | [View Design](app/design/summary.png)     |
| Budget       | [View Design](app/design/budget.png)      |

The implemented application extends the original design with additional functionality and an updated visual interface.

## Technology Stack

| Component          | Technology                                                   |
| ------------------ | ------------------------------------------------------------ |
| Mobile Application | Flutter and Dart                                             |
| Backend            | Python and FastAPI                                           |
| Database           | MySQL-compatible relational database (MariaDB)               |
| API Communication  | REST API using JSON over HTTP                                |
| Authentication     | Token-based authentication (JWT)                             |
| Password Storage   | Password hashing                                             |
| Development Tools  | Visual Studio Code, Flutter SDK, Android SDK, Git and GitHub |

## System Architecture

SpendWise uses a client-server architecture.

```text
Flutter Mobile Application
          |
          | HTTP / JSON
          |
     FastAPI Backend
          |
          | Database Queries
          |
     MariaDB Database
```

The Flutter application handles user interaction and communicates with the backend through REST API requests. The backend handles authentication, business logic, and database operations.

## Database Design

The original system design defines five main database entities:

1. **Users** — registered user information and authentication details.
2. **Accounts** — payment accounts associated with users.
3. **Categories** — expense categories.
4. **Expenses** — recorded spending transactions.
5. **Budgets** — monthly spending limits.

The database design and entity relationships are documented in the system design document.

## Repository Structure

```text
expense-tracker-capstone/
├── README.md
├── app/
│   ├── android/
│   ├── assets/
│   ├── design/
│   ├── screenshots/
│   ├── lib/
│   │   ├── models/
│   │   ├── screens/
│   │   ├── services/
│   │   ├── utils/
│   │   └── widgets/
│   ├── pubspec.yaml
│   └── README.md
├── backend/
└── docs/
```

## Running the Flutter Application

### Prerequisites

- Flutter SDK
- Dart SDK (included with Flutter)
- Android SDK
- Visual Studio Code or Android Studio
- Android device or emulator
- Running SpendWise backend

### Steps

Clone the repository:

```bash
git clone https://github.com/arafafiqmale9-maker/expense-tracker-capstone.git
```

Open the Flutter application directory:

```bash
cd expense-tracker-capstone/app
```

Install dependencies:

```bash
flutter pub get
```

Check available devices:

```bash
flutter devices
```

Run the application:

```bash
flutter run
```

**Backend connection:** The Flutter application must be configured to reach the running FastAPI server. When testing on a physical Android device, use a backend address accessible from that device rather than `localhost` on the phone.

## Backend and API

The backend is developed using FastAPI and provides REST endpoints for authentication, expense management, accounts, categories, budgets, and spending summaries.

FastAPI also provides interactive API documentation through its Swagger interface at `/docs` when the backend server is running.

Refer to the backend documentation for the required environment configuration, database setup, and server startup procedure.

## Project Documentation

The project documentation includes:

- Problem statement and user requirements
- Functional and non-functional requirements
- User stories
- Entity Relationship Diagram (ERD)
- Data dictionary
- API endpoint specifications
- Original Figma screen designs
- Implemented application screenshots

[View the System Analysis and Design Document](docs/Design_Document.pdf)


## Project Status

The SpendWise Flutter application has been developed and tested with its backend, including authentication, expense management, budgeting, and spending summaries.

Final repository integration, documentation updates, and demonstration preparation are ongoing.


**SpendWise — Track your spending. Manage your money.**
