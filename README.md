# J Cash Memo App

A comprehensive, cross-platform Flutter application designed for small businesses and individuals to manage cash and credit (Udhar) transactions, generate professional PDF invoices, and maintain party-wise ledgers seamlessly.

## 🚀 Key Features

### 1. Invoice & Bill Creation
* **Cash & Credit (Udhar) Memos**: Easily toggle between generating cash receipts or tracking credit invoices.
* **Smart Autocomplete**: The Party Name field remembers previous entries and intelligently suggests existing parties to speed up data entry.
* **Dynamic Line Items**: Add, edit, or delete multiple bill items effortlessly. Total amounts are calculated automatically (Qty × Rate).
* **Opening Balances**: Option to manually inject a past balance into a new transaction to bring accounts up to speed.

### 2. Cash Management (Cash Jama)
* **Dedicated Payment Entry**: A dedicated tab for logging incoming cash payments against specific parties to offset their Udhar (credit) balance.
* **Instant Ledger Updates**: Submitting a Cash Jama immediately deducts from the party's outstanding total.

### 3. Comprehensive Party History
* **Detailed Ledger**: View a complete chronological history of every transaction (Bills and Cash Payments) for any specific party.
* **Real-time Net Balances**: At-a-glance visualization of a party's Total Credit, Total Cash Paid, and current Outstanding Balance.
* **Edit & Delete Controls**: Full CRUD capabilities directly from the history view. Deleting a party smartly cascades and cleans up all associated invoices to save storage.

### 4. Professional PDF Generation & Built-in Viewer
* **Instant PDF Rendering**: Converts any bill or receipt into a highly professional PDF document instantly.
* **Full-screen PDF Preview**: A built-in, native PDF viewer that allows smooth scrolling without overlapping app navigation.
* **Account Statements**: When generating a PDF, the app intelligently appends a historical ledger statement at the bottom of the document, showing the party's past transactions and net balance.
* **Share & Print**: Native integration to share the PDF via WhatsApp, Email, or directly print it to a wireless printer.

### 5. Data Safety & Cloud Sync (Android)
* **Local First**: Built on robust local SQLite databases for lightning-fast, offline-first performance.
* **Google Drive Integration**: Built-in capability to securely back up your entire database to your personal Google Drive and restore it when changing devices. *(Requires Firebase configuration)*.

### 6. Cross-Platform & Polished UX
* **Web & Android Ready**: Uses `sqflite_common_ffi_web` to seamlessly run the database logic inside desktop web browsers, alongside the native Android APK.
* **Frictionless Workflows**: Smart auto-clearing forms, automatic keyboard dismissal upon PDF preview, and intuitive navigation.
* **Custom Branding**: Fully branded with the official "J Cash Memo" application icon.

---

## 🛠️ Tech Stack
* **Framework**: Flutter (Dart)
* **Database**: `sqflite` (Android) / `sqflite_common_ffi_web` & `sqlite3.wasm` (Web)
* **State Management**: Provider
* **PDF Generation**: `pdf` & `printing` packages
* **Cloud Sync**: `google_sign_in` & `googleapis` (Drive v3)
