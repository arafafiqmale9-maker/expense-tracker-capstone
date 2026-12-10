import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/expense.dart';
import 'account_service.dart';
import 'api_config.dart';
import 'auth_service.dart';
import 'category_service.dart';

class ExpenseService {
  ExpenseService._();

  static final ExpenseService instance = ExpenseService._();

  String _requireToken() {
    final token = AuthService.instance.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Please log in first.');
    }

    return token;
  }

  Map<String, String> _headers(String token) {
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _monthKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  void _checkResponse(http.Response response, String action) {
    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode == 403) {
      throw Exception('You do not have permission to $action this record.');
    }

    if (response.statusCode == 404) {
      throw Exception('Record not found.');
    }

    if (response.statusCode == 422) {
      throw Exception('Invalid details: ${response.body}');
    }

    throw Exception(
      'Could not $action '
      '(${response.statusCode}): ${response.body}',
    );
  }

  Future<Map<String, dynamic>> _expenseBody(Expense expense) async {
    final results = await Future.wait([
      AccountService.instance.getAccounts(),
      CategoryService.instance.getCategories(),
    ]);

    final accounts = results[0] as List<MoneyAccount>;
    final categories = results[1] as List<ExpenseCategoryOption>;

    final matchingAccounts = accounts.where(
      (account) => account.name == expense.account,
    );

    if (matchingAccounts.isEmpty) {
      throw Exception('Selected account was not found.');
    }

    final matchingCategories = categories.where(
      (category) => category.name == expense.category,
    );

    if (matchingCategories.isEmpty) {
      throw Exception('Selected category was not found.');
    }

    return {
      'account_id': matchingAccounts.first.id,
      'category_id': matchingCategories.first.id,
      'amount': expense.amount,
      'expense_date': _formatDate(expense.date),
      'description': expense.description,
    };
  }

  // EXPENSES: GET
  Future<List<Expense>> getExpenses({String search = '', String? month}) async {
    final token = _requireToken();

    final results = await Future.wait([
      http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/expenses/'),
            headers: _headers(token),
          )
          .timeout(const Duration(seconds: 15)),
      AccountService.instance.getAccounts(),
      CategoryService.instance.getCategories(),
    ]);

    final response = results[0] as http.Response;
    final accounts = results[1] as List<MoneyAccount>;
    final categories = results[2] as List<ExpenseCategoryOption>;

    if (response.statusCode != 200) {
      _checkResponse(response, 'load expenses');
    }

    final decoded = jsonDecode(response.body) as List<dynamic>;

    final accountNames = {
      for (final account in accounts) account.id: account.name,
    };

    final categoryNames = {
      for (final category in categories) category.id: category.name,
    };

    final expenses = decoded.map((item) {
      final data = item as Map<String, dynamic>;

      final accountId = (data['account_id'] as num).toInt();
      final categoryId = (data['category_id'] as num).toInt();

      return Expense(
        id: (data['id'] as num).toInt(),
        amount: double.parse(data['amount'].toString()),
        category: categoryNames[categoryId] ?? 'Unknown category',
        account: accountNames[accountId] ?? 'Unknown account',
        date: DateTime.parse(data['expense_date'].toString()),
        description: data['description']?.toString() ?? '',
      );
    }).toList();

    final query = search.trim().toLowerCase();

    final filtered = expenses.where((expense) {
      if (month != null && _monthKey(expense.date) != month) {
        return false;
      }

      if (query.isEmpty) return true;

      return expense.category.toLowerCase().contains(query) ||
          expense.account.toLowerCase().contains(query) ||
          expense.description.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      final byDate = b.date.compareTo(a.date);

      return byDate != 0 ? byDate : (b.id ?? 0).compareTo(a.id ?? 0);
    });

    return filtered;
  }

  // EXPENSES: POST
  Future<void> addExpense(Expense expense) async {
    final token = _requireToken();
    final body = await _expenseBody(expense);

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/expenses/'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 201) return;

    _checkResponse(response, 'save expense');
  }

  // EXPENSES: PUT
  Future<void> updateExpense(Expense expense) async {
    final token = _requireToken();

    if (expense.id == null) {
      throw Exception('Expense ID is missing.');
    }

    final body = await _expenseBody(expense);

    final response = await http
        .put(
          Uri.parse('${ApiConfig.baseUrl}/expenses/${expense.id}'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) return;

    _checkResponse(response, 'update expense');
  }

  // EXPENSES: DELETE
  Future<void> deleteExpense(int id) async {
    final token = _requireToken();

    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/expenses/$id'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    _checkResponse(response, 'delete expense');
  }

  // SPENDING TOTAL
  Future<double> getTotalSpent(String month) async {
    final expenses = await getExpenses(month: month);

    return expenses.fold<double>(0, (sum, expense) => sum + expense.amount);
  }

  // CATEGORY TOTALS
  Future<Map<String, double>> getCategoryTotals(String month) async {
    final expenses = await getExpenses(month: month);

    final totals = <String, double>{};

    for (final expense in expenses) {
      totals[expense.category] =
          (totals[expense.category] ?? 0) + expense.amount;
    }

    return totals;
  }

  // BUDGETS: GET
  // Retrieve the logged-in user's budget records.
  Future<List<Map<String, dynamic>>> _getBudgets() async {
    final token = _requireToken();

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/budgets/'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      _checkResponse(response, 'load budgets');
    }

    final decoded = jsonDecode(response.body) as List<dynamic>;

    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  // BUDGETS: GET MONTHLY BUDGET
  Future<double?> getBudget(String month) async {
    final budgets = await _getBudgets();

    for (final budget in budgets) {
      if (budget['month']?.toString() == month) {
        return double.parse(budget['amount'].toString());
      }
    }

    return null;
  }

  // BUDGETS: CREATE OR UPDATE
  Future<void> saveBudget(String month, double amount) async {
    if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(month)) {
      throw Exception('Invalid budget month.');
    }

    if (!amount.isFinite || amount <= 0) {
      throw Exception('Budget amount must be greater than zero.');
    }

    final token = _requireToken();

    final budgets = await _getBudgets();

    Map<String, dynamic>? existingBudget;

    for (final budget in budgets) {
      if (budget['month']?.toString() == month) {
        existingBudget = budget;
        break;
      }
    }

    final body = jsonEncode({'month': month, 'amount': amount});

    if (existingBudget == null) {
      // Create a new monthly budget.
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/budgets/'),
            headers: _headers(token),
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 201) return;

      _checkResponse(response, 'create budget');
    } else {
      // Update the existing monthly budget.
      final budgetId = (existingBudget['id'] as num).toInt();

      final response = await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/budgets/$budgetId'),
            headers: _headers(token),
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) return;

      _checkResponse(response, 'update budget');
    }
  }

  // BUDGETS: DELETE
  Future<void> deleteBudget(String month) async {
    if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(month)) {
      throw Exception('Invalid budget month.');
    }

    final token = _requireToken();
    final budgets = await _getBudgets();

    Map<String, dynamic>? existingBudget;

    for (final budget in budgets) {
      if (budget['month']?.toString() == month) {
        existingBudget = budget;
        break;
      }
    }

    if (existingBudget == null) {
      throw Exception('No budget exists for the selected month.');
    }

    final budgetId = (existingBudget['id'] as num).toInt();

    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/budgets/$budgetId'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    _checkResponse(response, 'delete budget');
  }
}
