# flutter_expense_app

A new Flutter project.

## Updates (2026-04-15)

### Cash Flow Calculation Fixed
- ✅ Home page cash flow now uses **EXACT same calculation as Detailed Accounts Page**
- ✅ Earned amount matches perfectly with Detailed Accounts monthly total
- ✅ Excludes: Al Meezan, Pak Qatar, investments, deleted entries, recovered entries, internal transfers
- ✅ Excludes third-party funds from earned calculation
- ✅ Monthly earned = all actual external deposits this month (no title filtering)
- ✅ Monthly spent = only actual expenses from this month
- ✅ Removed salary-only filtering that was causing wrong totals
- ✅ Earned bar = % of monthly salary received
- ✅ Spent bar = % of earned money actually spent

## Updates (2026-04-05)

### Investments
- Multiple investment institutions supported (e.g., Al Meezan + Pak Qatar) with tabs on the Investments screen.
- Investment transfers/withdrawals no longer hardcode a single institution; investment entries are tagged for reliable classification.
- Savings now include all investment institutions (not just the first one).

### Detailed Accounts
- Deposits view shows all external deposits (not salary-only) and excludes internal transfers.
- Investment-related deposits are shown as monthly combined totals (details remain in the Investments screen).
- Entries with title "Recovered" are excluded from Detailed Accounts.
- Deposit entries can be deleted from Detailed Accounts (swipe to delete). If needed, deletion can deduct cumulatively across multiple accounts.

### Third-Party Funds
- Third-party funds added (money held for other people) with per-person balance tracking and a monthly summary screen.
- Available under Accounts: per-person list + details; Add New supports adding third-party funds.
- Add Expense supports spending from third-party funds (optional toggle); these expenses do not impact personal expense totals.
- Included in Backup/Restore (Firestore collections) and stored locally per user.

### Auth/Startup Stability
- Fixed startup crash/navigation loop between Login and Home on fresh installs.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
