part of 'home_bloc.dart';

class HomeState {
  final int balanceValue;
  final int expenseValue;
  final int tempBalance;
  final int filterBalance;
  final int tempExpenseBalance;
  final int cashFlow;
  final int debtPaid;
  final int investmentBalance;
  final int savingsBalance;
  final double cashFlowEarnedValue;
  final double budgetValue;
  final double cashFlowSpentValue;
  final int salary;
  final int monthlyExternalIncome;
  final String fullName;
  final String firstName;
  final String status;
  final String expenseDates;
  final double debtOwedValue;
  final double debtPaidValue;
  final List<String> monthNames;
  final bool isObscure;
  final bool isSalaryObscure;
  final bool hasRun;
  final String selectedAccount;
  final String selectedExpense;
  final String firstSelectedAccount;
  final String secondSelectedAccount;
  final String searchCategory;
  final String email;
  final List<Map<String, dynamic>> allAccounts;
  final List<Map<String, dynamic>> myAccounts;
  final List<Map<String, dynamic>> myExpenses;
  final List<Map<String, dynamic>> allExpenses;
  final List<Map<String, dynamic>> statementList;
  final List<Map<String, dynamic>> cardsList;
  final List<Map<String, dynamic>> investmentAccountList;
  final List<Map<String, dynamic>> savingsList;
  final List<Map<String, dynamic>> newExpenseListWithType;
  final List<List<Color>> gradientColorsList;
  final List<Map<String, dynamic>> aggregatedAccountsList;

  /// Per account, everything physically sitting there: own money plus
  /// entrusted third-party money. Investment funds are never part of it.
  final List<Map<String, dynamic>> aggregatedHeldAccountsList;
  final List<Map<String, dynamic>> aggregatedExpensesList;
  final List<Map<String, dynamic>> aggregatedInvestmentList;
  final bool isConnected;
  final String message;
  final List<Map<String, dynamic>> filteredStatementList;
  final List<Map<String, dynamic>> icons;
  final String uuid;
  final int profit;
  final String startDate;
  final String endDate;
  final List<Map<String, dynamic>> filteredExpenseList;
  final List<Map<String, dynamic>> filteredStatementListByType;
  final List<String> filterOptionsList;
  final String filterSelectedOption;
  final String type;
  final String expenseType;
  final bool isLoading;
  final bool isSearchLoading;
  final List<Map<String, dynamic>> searchResults;
  final bool hasSearched;
  final int currentPage;
  final int itemsPerPage;
  final List<Map<String, dynamic>> accountsPayable;
  final List<Map<String, dynamic>> accountsReceivable;
  final List<Map<String, dynamic>> thirdPartyLedger;
  final List<Map<String, dynamic>> aggregatedThirdPartyPeople;
  HomeState({
    this.currentPage = 0,
    this.searchCategory = 'All',
    this.itemsPerPage = 20,
    this.email = "",
    this.profit = 0,
    this.debtPaid = 0,
    this.expenseType = '',
    this.startDate = '',
    this.endDate = '',
    this.message = '',
    this.type = '',
    this.hasRun = false,
    this.uuid = '',
    this.fullName = '',
    this.firstName = '',
    this.isLoading = false,
    this.isSearchLoading = false,
    this.filteredStatementListByType = const [],
    this.newExpenseListWithType = const [],
    this.searchResults = const [],
    this.accountsPayable = const [],
    this.accountsReceivable = const [],
    this.thirdPartyLedger = const [],
    this.aggregatedThirdPartyPeople = const [],
    this.hasSearched = false,
    this.expenseDates = '',
    this.cashFlowEarnedValue = 0.0,
    this.investmentBalance = 0,
    this.cashFlowSpentValue = 0.0,
    this.salary = 0,
    this.monthlyExternalIncome = 0,
    this.balanceValue = 0,
    this.isConnected = true,
    this.status = '',
    this.savingsBalance = 0,
    this.budgetValue = 0.0,
    this.expenseValue = 0,
    this.filterBalance = 0,
    this.cashFlow = 0,
    this.debtOwedValue = 0.0,
    this.debtPaidValue = 0.0,
    this.tempBalance = 0,
    this.tempExpenseBalance = 0,
    this.isObscure = true,
    this.isSalaryObscure = true,
    this.myAccounts = const [],
    this.savingsList = const [],
    this.myExpenses = const [],
    this.aggregatedAccountsList = const [],
    this.aggregatedHeldAccountsList = const [],
    this.cardsList = const [],
    this.aggregatedExpensesList = const [],
    this.investmentAccountList = const [],
    this.aggregatedInvestmentList = const [],
    this.statementList = const [],
    this.selectedAccount = '',
    this.selectedExpense = '',
    this.firstSelectedAccount = '',
    this.secondSelectedAccount = '',
    this.filterSelectedOption = '',
    this.filteredStatementList = const [],
    this.filteredExpenseList = const [],
    this.monthNames = const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ],
    this.filterOptionsList = const [
      "all",
      "custom",
      "daily",
      "monthly",
      "annualy",
    ],
    this.icons = const [
      {"image_text": "accounts", "asset_name": '', "page": AccountsPage()},
      {"image_text": "deposit", "asset_name": '', "page": null},
      {
        "image_text": "detailed",
        "asset_name": '',
        "page": DetailedAccountsPage(),
      },
      {"image_text": "transfer", "asset_name": '', "page": null},
      {"image_text": "expenses", "asset_name": '', "page": ExpensesPage()},
      {"image_text": "Add Expense", "asset_name": 'add_expense', "page": null},
      {
        "image_text": "investments",
        "asset_name": '',
        "page": InvestmentsPage(),
      },
      {"image_text": "savings", "asset_name": '', "page": SavingsPage()},
      {"image_text": "zakat", "asset_name": '', "page": ZakatPage()},
      {
        "image_text": "statements",
        "asset_name": '',
        "page": StatementSummaryPage(),
      },
      {"image_text": "analytics", "asset_name": '', "page": AnalyticsPage()},
      {"image_text": "search", "asset_name": '', "page": SearchPage()},
      // {"image_text": "loans", "asset_name": 'loan', "page": null},
    ],
    this.allAccounts = const [
      {"name": "Cash", "logo": "assets/images/banks/cash.png"},
      {"name": "Bank Al Habib", "logo": "assets/images/banks/bahl.png"},
      {"name": "Naya Pay", "logo": "assets/images/banks/nayapay.png"},
      {"name": "Allied Bank", "logo": "assets/images/banks/abl.png"},
      {"name": "Al Meezan", "logo": "assets/images/banks/almeezan.png"},
      {"name": "Habib Bank", "logo": "assets/images/banks/hbl.png"},
      {"name": "Standard Chattered", "logo": "assets/images/banks/sc.png"},
      {"name": "Jazz Cash", "logo": "assets/images/banks/jazzcash.png"},
      {"name": "Soneri Bank", "logo": "assets/images/banks/soneri.png"},
      {"name": "Meezan Bank", "logo": "assets/images/banks/meezanbank.png"},
      {"name": "United Bank Limited", "logo": "assets/images/banks/ubl.png"},
      {"name": "Easy Paisa", "logo": "assets/images/banks/easypaisa.png"},
      {"name": "Faysal Bank", "logo": "assets/images/banks/faysal.png"},
      {"name": "Natianal Bank", "logo": "assets/images/banks/nbp.png"},
      {"name": "Sada Pay", "logo": "assets/images/banks/sadapay.png"},
      {"name": "Pak Qatar", "logo": "assets/images/banks/pakqatar.png"},
      {"name": "Pounds", "logo": "assets/images/banks/pounds.png"},
    ],
    this.allExpenses = const [
      {"name": "Medical", "logo": "assets/images/expenses/doctor-white.png"},
      {"name": "Junk Food", "logo": "assets/images/expenses/eating-out.png"},
      {
        "name": "Indoor Games",
        "logo": "assets/images/expenses/football-white.png",
      },
      {"name": "Membership", "logo": "assets/images/expenses/gym-white.png"},
      {
        "name": "Top Up",
        "logo": "assets/images/expenses/mobile-top-up-white.png",
      },
      {
        "name": "Bike Expense",
        "logo": "assets/images/expenses/bike-expense.png",
      },
      {
        "name": "Chicken Feed",
        "logo": "assets/images/expenses/chicken-feed.png",
      },
      {
        "name": "Laptop Expense",
        "logo": "assets/images/expenses/laptop-expense.png",
      },
      {"name": "Beneficiary", "logo": "assets/images/expenses/beneficiary.png"},
      {"name": "Miscellaneous", "logo": "assets/images/expenses/misc.png"},
      {"name": "Sadqa", "logo": "assets/images/expenses/sadqa.png"},
      {"name": "Apparel", "logo": "assets/images/expenses/apparel.png"},
      {
        "name": "Wedding Expense",
        "logo": "assets/images/expenses/wedding-expense.png",
      },
      {
        "name": "Room Renovation",
        "logo": "assets/images/expenses/room-renovation.png",
      },
      {"name": "Loan", "logo": "assets/images/expenses/loans.png"},
    ],
    this.gradientColorsList = const [
      [Color(0xFFF6CEBE), Color(0xFFFF8454)],
      [Color(0xFFB3A8E9), Color(0xFF4E31DE)],
      [Color(0xFFACF3E1), Color(0xFF01F7B7)],
      [Color(0xFFFCE29A), Color(0xFFFFC72D)],
      [Color(0xFFA2B6EA), Color(0xFF4476F4)],
      [Color(0xFFFBBEBE), Color(0xFFFF4A4A)],
      [Color(0xFFFEA5B3), Color(0xFFFF577F)],
      [Color(0xFFABDAF7), Color(0xFF2196F3)],
      [Color(0xFFD5FFD7), Color(0xFF4CAF50)],
      [Color(0xFFFFF2AE), Color(0xFFFFC107)],
      [Color(0xFFD0BDF4), Color(0xFF8E44AD)],
      [Color(0xFFFFC1C1), Color(0xFFEA2027)],
      [Color(0xFFF6CEBE), Color(0xFFFF8454)],
      [Color(0xFFB3A8E9), Color(0xFF4E31DE)],
      [Color(0xFFACF3E1), Color(0xFF01F7B7)],
      [Color(0xFFFCE29A), Color(0xFFFFC72D)],
      [Color(0xFFA2B6EA), Color(0xFF4476F4)],
      [Color(0xFFFBBEBE), Color(0xFFFF4A4A)],
      [Color(0xFFFEA5B3), Color(0xFFFF577F)],
      [Color(0xFFABDAF7), Color(0xFF2196F3)],
      [Color(0xFFD5FFD7), Color(0xFF4CAF50)],
      [Color(0xFFFFF2AE), Color(0xFFFFC107)],
      [Color(0xFFD0BDF4), Color(0xFF8E44AD)],
      [Color(0xFFFFC1C1), Color(0xFFEA2027)],
      [Color(0xFFF6CEBE), Color(0xFFFF8454)],
      [Color(0xFFB3A8E9), Color(0xFF4E31DE)],
      [Color(0xFFACF3E1), Color(0xFF01F7B7)],
      [Color(0xFFFCE29A), Color(0xFFFFC72D)],
      [Color(0xFFA2B6EA), Color(0xFF4476F4)],
      [Color(0xFFFBBEBE), Color(0xFFFF4A4A)],
      [Color(0xFFFEA5B3), Color(0xFFFF577F)],
      [Color(0xFFABDAF7), Color(0xFF2196F3)],
      [Color(0xFFD5FFD7), Color(0xFF4CAF50)],
      [Color(0xFFFFF2AE), Color(0xFFFFC107)],
      [Color(0xFFD0BDF4), Color(0xFF8E44AD)],
      [Color(0xFFFFC1C1), Color(0xFFEA2027)],
    ],
  });

  /// Accounts offered by the transfer pickers, carrying own + entrusted money:
  /// cash in an account is interchangeable, and the entrusted ledger tracks
  /// whose it is separately. Investment funds live on the Investments tab
  /// only, so they are never a source or a destination, and an account whose
  /// combined balance is zero holds no money at all, so it is not offered.
  List<Map<String, dynamic>> get transferAccountOptions =>
      aggregatedHeldAccountsList;

  FinancialOverview get financialOverview => FinancialOverview._(
    bankAccounts: _sumRows(aggregatedHeldAccountsList),
    personalCash: tempBalance,
    receivable: _sumRows(accountsReceivable),
    investments: investmentBalance,
    entrustedTotal: aggregatedThirdPartyPeople.fold(
      0,
      (total, p) => total + _rowInt(p['balance']),
    ),
    entrustedInvested: aggregatedThirdPartyPeople.fold(
      0,
      (total, p) => total + _rowInt(p['inInvestments']),
    ),
    payable: _sumRows(accountsPayable).abs(),
  );

  static int _rowInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  static int _sumRows(List<Map<String, dynamic>> rows) =>
      rows.fold(0, (total, row) => total + _rowInt(row['amount']));

  HomeState copyWith({
    double? cashFlowEarnedValue,
    double? cashFlowSpentValue,
    double? budgetValue,
    int? salary,
    int? monthlyExternalIncome,
    double? debtOwedValue,
    double? debtPaidValue,
    int? balanceValue,
    int? expenseValue,
    int? tempBalance,
    int? tempExpenseBalance,
    String? message,
    String? expenseType,
    int? cashFlow,
    int? investmentBalance,
    int? filterBalance,
    int? savingsBalance,
    int? profit,
    bool? isObscure,
    bool? isSalaryObscure,
    int? debtPaid,
    String? uuid,
    String? selectedAccount,
    String? selectedExpense,
    String? firstSelectedAccount,
    String? secondSelectedAccount,
    String? filterSelectedOption,
    String? expenseDates,
    String? fullName,
    String? firstName,
    String? email,
    bool? isConnected,
    bool? isLoading,
    bool? isSearchLoading,
    int? currentPage,
    int? itemsPerPage,
    List<Map<String, dynamic>>? investmentAccountList,
    List<Map<String, dynamic>>? newExpenseListWithType,
    List<String>? filterOptionsList,
    List<String>? monthNames,
    List<Map<String, dynamic>>? filteredExpenseList,
    List<Map<String, dynamic>>? accountsPayable,
    List<Map<String, dynamic>>? accountsReceivable,
    List<Map<String, dynamic>>? thirdPartyLedger,
    List<Map<String, dynamic>>? aggregatedThirdPartyPeople,
    List<Map<String, dynamic>>? savingsList,
    List<Map<String, dynamic>>? cardsList,
    List<Map<String, dynamic>>? aggregatedInvestmentList,
    List<Map<String, dynamic>>? allAccounts,
    List<Map<String, dynamic>>? myAccounts,
    List<Map<String, dynamic>>? allExpenses,
    List<Map<String, dynamic>>? myExpenses,
    List<Map<String, dynamic>>? aggregatedAccountsList,
    List<Map<String, dynamic>>? aggregatedHeldAccountsList,
    List<Map<String, dynamic>>? aggregatedExpensesList,
    List<Map<String, dynamic>>? statementList,
    List<Map<String, dynamic>>? filteredStatementList,
    List<Map<String, dynamic>>? filteredStatementListByType,
    List<Map<String, dynamic>>? icons,
    List<Map<String, dynamic>>? searchResults,
    List<List<Color>>? gradientColorsList,
    String? startDate,
    String? endDate,
    String? type,
    bool? hasRun,
    bool? hasSearched,
    String? searchCategory,
    String? status,
  }) {
    return HomeState(
      type: type ?? this.type,
      profit: profit ?? this.profit,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      cashFlowEarnedValue: cashFlowEarnedValue ?? this.cashFlowEarnedValue,
      cashFlowSpentValue: cashFlowSpentValue ?? this.cashFlowSpentValue,
      salary: salary ?? this.salary,
      monthlyExternalIncome:
          monthlyExternalIncome ?? this.monthlyExternalIncome,
      debtOwedValue: debtOwedValue ?? this.debtOwedValue,
      debtPaidValue: debtPaidValue ?? this.debtPaidValue,
      balanceValue: balanceValue ?? this.balanceValue,
      expenseValue: expenseValue ?? this.expenseValue,
      investmentBalance: investmentBalance ?? this.investmentBalance,
      newExpenseListWithType:
          newExpenseListWithType ?? this.newExpenseListWithType,
      cashFlow: cashFlow ?? this.cashFlow,
      tempBalance: tempBalance ?? this.tempBalance,
      tempExpenseBalance: tempExpenseBalance ?? this.tempExpenseBalance,
      expenseType: expenseType ?? this.expenseType,
      isObscure: isObscure ?? this.isObscure,
      isSalaryObscure: isSalaryObscure ?? this.isSalaryObscure,
      message: message ?? this.message,
      allAccounts: allAccounts ?? this.allAccounts,
      hasRun: hasRun ?? this.hasRun,
      firstName: firstName ?? this.firstName,
      myAccounts: myAccounts ?? this.myAccounts,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      allExpenses: allExpenses ?? this.allExpenses,
      savingsBalance: savingsBalance ?? this.savingsBalance,
      debtPaid: debtPaid ?? this.debtPaid,
      savingsList: savingsList ?? this.savingsList,
      accountsPayable: accountsPayable ?? this.accountsPayable,
      accountsReceivable: accountsReceivable ?? this.accountsReceivable,
      thirdPartyLedger: thirdPartyLedger ?? this.thirdPartyLedger,
      aggregatedThirdPartyPeople:
          aggregatedThirdPartyPeople ?? this.aggregatedThirdPartyPeople,
      filteredExpenseList: filteredExpenseList ?? this.filteredExpenseList,
      filterOptionsList: filterOptionsList ?? this.filterOptionsList,
      filterSelectedOption: filterSelectedOption ?? this.filterSelectedOption,
      expenseDates: expenseDates ?? this.expenseDates,
      aggregatedAccountsList:
          aggregatedAccountsList ?? this.aggregatedAccountsList,
      aggregatedHeldAccountsList:
          aggregatedHeldAccountsList ?? this.aggregatedHeldAccountsList,
      aggregatedExpensesList:
          aggregatedExpensesList ?? this.aggregatedExpensesList,
      searchResults: searchResults ?? this.searchResults,
      myExpenses: myExpenses ?? this.myExpenses,
      selectedAccount: selectedAccount ?? this.selectedAccount,
      selectedExpense: selectedExpense ?? this.selectedExpense,
      filterBalance: filterBalance ?? this.filterBalance,
      aggregatedInvestmentList:
          aggregatedInvestmentList ?? this.aggregatedInvestmentList,
      firstSelectedAccount: firstSelectedAccount ?? this.firstSelectedAccount,
      secondSelectedAccount:
          secondSelectedAccount ?? this.secondSelectedAccount,
      investmentAccountList:
          investmentAccountList ?? this.investmentAccountList,
      budgetValue: budgetValue ?? this.budgetValue,
      uuid: uuid ?? this.uuid,
      filteredStatementList:
          filteredStatementList ?? this.filteredStatementList,
      filteredStatementListByType:
          filteredStatementListByType ?? this.filteredStatementListByType,
      icons: icons ?? this.icons,
      cardsList: cardsList ?? this.cardsList,
      statementList: statementList ?? this.statementList,
      gradientColorsList: gradientColorsList ?? this.gradientColorsList,
      status: status ?? this.status,
      monthNames: monthNames ?? this.monthNames,
      isLoading: isLoading ?? this.isLoading,
      isSearchLoading: isSearchLoading ?? this.isSearchLoading,
      hasSearched: hasSearched ?? this.hasSearched,
      currentPage: currentPage ?? this.currentPage,
      itemsPerPage: itemsPerPage ?? this.itemsPerPage,
      searchCategory: searchCategory ?? this.searchCategory,
      isConnected: isConnected ?? this.isConnected,
    );
  }
}

/// Read-only presentation of the money the app already tracks. Entrusted money
/// sits inside [bankAccounts] and [investments], so it is subtracted once as a
/// liability rather than removed from the asset lines.
class FinancialOverview {
  final int bankAccounts;
  final int personalCash;
  final int receivable;
  final int investments;
  final int entrustedTotal;
  final int entrustedInvested;
  final int payable;

  FinancialOverview._({
    required this.bankAccounts,
    required this.personalCash,
    required this.receivable,
    required this.investments,
    required this.entrustedTotal,
    required this.entrustedInvested,
    required this.payable,
  });

  int get entrustedInAccounts => entrustedTotal - entrustedInvested;
  int get personalInvestments => investments - entrustedInvested;
  int get totalCashAndReceivables => bankAccounts + receivable;
  int get totalAssets => totalCashAndReceivables + investments;
  int get totalLiabilities => entrustedTotal + payable;
  int get netPersonalWorth => totalAssets - totalLiabilities;
}
