import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/constants.dart';
import '../../bloc/home_bloc.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final HomeBloc homeBloc = HomeBloc();
  final TextEditingController searchController = TextEditingController();
  final List<String> searchCategories = ['All', 'Accounts', 'Expenses'];

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
    homeBloc.add(InitSearchPage());
  }

  @override
  void dispose() {
    homeBloc.close();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "SEARCH",
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: BlocBuilder<HomeBloc, HomeState>(
        bloc: homeBloc,
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Search input field
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Search accounts and expenses...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  searchController.clear();
                                  homeBloc.add(
                                    SearchTransactions(
                                      query: '',
                                      category: state.searchCategory,
                                    ),
                                  );
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                      onChanged: (value) {
                        homeBloc.add(
                          SearchTransactions(
                            query: value,
                            category: state.searchCategory,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // Category filter
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Filter by category:",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        DropdownButton<String>(
                          value: state.searchCategory,
                          onChanged: (String? newValue) {
                            if (newValue == null) return;
                            homeBloc.add(
                              ChangeSearchCategory(category: newValue),
                            );
                            homeBloc.add(
                              SearchTransactions(
                                query: searchController.text,
                                category: newValue,
                              ),
                            );
                          },
                          items: searchCategories.map<DropdownMenuItem<String>>(
                            (String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              );
                            },
                          ).toList(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Results or loading indicator
              Expanded(
                child: state.isSearchLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.searchResults.isEmpty &&
                          searchController.text.isNotEmpty
                    ? _buildNoResultsFound()
                    : !state.hasSearched
                    ? _buildInitialSearchState()
                    : _buildSearchResults(state),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInitialSearchState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            "Enter a search term to find accounts and expenses",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsFound() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            "No results found for '${searchController.text}'",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[700]),
          ),
          const SizedBox(height: 8),
          Text(
            "Try a different search term or category",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(HomeState state) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.searchResults.length,
      itemBuilder: (context, index) {
        final transaction = state.searchResults[index];

        // Determine if it's an expense or income
        bool isExpense =
            (transaction['type'] == 'expense' ||
            (transaction['amount'] < 0 && transaction['type'] == 'account'));
        int amount = transaction['amount'].abs();
        String amountText = isExpense ? "- Rs. $amount" : "+ Rs. $amount";
        Color amountColor = isExpense ? errorRed : successGreen;

        return Card(
          elevation: 2,
          color: white,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date and time row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          transaction['date'] ?? 'N/A',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      transaction['time'] ?? 'N/A',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
                const Divider(),

                // Transaction details row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Arrow icon
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isExpense ? Colors.red[50] : Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isExpense ? Icons.arrow_upward : Icons.arrow_downward,
                        color: isExpense ? errorRed : successGreen,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Title and subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaction['name'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            transaction['name'] != transaction['title']
                                ? transaction['title'] ?? 'Recovered'
                                : transaction['name'],
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Amount
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          amountText,
                          style: TextStyle(
                            color: amountColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              transaction['type'] == 'expense'
                                  ? "Expense:"
                                  : "Balance:",
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              "${transaction['balance'] ?? 0}.00",
                              style: TextStyle(
                                color: Colors.grey[800],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
