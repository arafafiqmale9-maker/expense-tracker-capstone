import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../models/expense_category.dart';
import '../services/account_service.dart';
import '../services/category_service.dart';
import '../services/expense_service.dart';
import '../utils/constants.dart';
import '../utils/format.dart';

/// Adds a new expense, or edits one when [expense] is given.
class AddExpenseScreen extends StatefulWidget {
  final Expense? expense;

  const AddExpenseScreen({super.key, this.expense});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String? _category;
  String? _account;
  late DateTime _date;
  bool _isSaving = false;

  // Accounts loaded dynamically from FastAPI.
  List<MoneyAccount> _accounts = [];
  bool _isLoadingAccounts = true;
  String? _accountsError;

  // Categories loaded dynamically from FastAPI.
  List<ExpenseCategoryOption> _categories = [];
  bool _isLoadingCategories = true;
  String? _categoriesError;

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();

    final e = widget.expense;
    _date = DateUtils.dateOnly(e?.date ?? DateTime.now());

    if (e != null) {
      _amountController.text = e.amount.round().toString();
      _descriptionController.text = e.description;
      _category = e.category;
      _account = e.account;
    }

    _dateController.text = formatDate(_date);

    // Fetch real accounts and categories from the backend.
    _loadAccounts();
    _loadCategories();
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await AccountService.instance.getAccounts();

      if (!mounted) return;

      setState(() {
        _accounts = accounts;
        _isLoadingAccounts = false;
        _accountsError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingAccounts = false;
        _accountsError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await CategoryService.instance.getCategories();

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _isLoadingCategories = false;
        _categoriesError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingCategories = false;
        _categoriesError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _dateController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );

    if (picked != null) {
      setState(() {
        _date = picked;
        _dateController.text = formatDate(picked);
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final expense = Expense(
        id: widget.expense?.id,
        amount: double.parse(_amountController.text.trim()),
        category: _category!,
        account: _account!,
        date: _date,
        description: _descriptionController.text.trim(),
      );

      if (_isEditing) {
        await ExpenseService.instance.updateExpense(expense);
      } else {
        await ExpenseService.instance.addExpense(expense);
      }

      if (!mounted) return;

      navigator.pop(true);

      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Expense updated' : 'Expense saved'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the expense. Please try again.'),
        ),
      );
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _dropdownItem(IconData icon, Color color, String text) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Text(text),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Expense' : 'Add Expense',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: kPrimaryGreen,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Amount
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: _decoration(
                      'Amount (UGX)',
                      Icons.payments_outlined,
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';

                      if (text.isEmpty) {
                        return 'Please enter the amount';
                      }

                      final amount = double.tryParse(text);

                      if (amount == null || amount <= 0) {
                        return 'Amount must be greater than 0';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // Category — loaded from FastAPI
                  DropdownButtonFormField<String>(
                    key: ValueKey('category-$_category-${_categories.length}'),
                    initialValue:
                        _categories.any(
                          (category) => category.name == _category,
                        )
                        ? _category
                        : null,
                    isExpanded: true,
                    decoration: _decoration('Category', Icons.category_outlined)
                        .copyWith(
                          helperText: _isLoadingCategories
                              ? 'Loading categories...'
                              : _categoriesError,
                          helperStyle: TextStyle(
                            color: _categoriesError == null
                                ? Colors.grey
                                : Colors.red,
                          ),
                        ),
                    items: _categories.map((category) {
                      final matchingIcons = ExpenseCategory.all.where(
                        (c) => c.name == category.name,
                      );

                      if (matchingIcons.isNotEmpty) {
                        final style = matchingIcons.first;

                        return DropdownMenuItem<String>(
                          value: category.name,
                          child: _dropdownItem(
                            style.icon,
                            style.color,
                            category.name,
                          ),
                        );
                      }

                      return DropdownMenuItem<String>(
                        value: category.name,
                        child: Text(category.name),
                      );
                    }).toList(),
                    onChanged: _isLoadingCategories || _categoriesError != null
                        ? null
                        : (value) {
                            setState(() {
                              _category = value;
                            });
                          },
                    validator: (value) =>
                        value == null ? 'Please choose a category' : null,
                  ),

                  const SizedBox(height: 20),

                  // Date
                  TextFormField(
                    controller: _dateController,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: _decoration(
                      'Date',
                      Icons.calendar_today_outlined,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Account — loaded from FastAPI
                  DropdownButtonFormField<String>(
                    key: ValueKey('account-$_account-${_accounts.length}'),
                    initialValue:
                        _accounts.any((account) => account.name == _account)
                        ? _account
                        : null,
                    isExpanded: true,
                    decoration:
                        _decoration(
                          'Account',
                          Icons.account_balance_wallet_outlined,
                        ).copyWith(
                          helperText: _isLoadingAccounts
                              ? 'Loading accounts...'
                              : _accountsError,
                          helperStyle: TextStyle(
                            color: _accountsError == null
                                ? Colors.grey
                                : Colors.red,
                          ),
                        ),
                    items: _accounts
                        .map(
                          (account) => DropdownMenuItem<String>(
                            value: account.name,
                            child: Text(account.name),
                          ),
                        )
                        .toList(),
                    onChanged: _isLoadingAccounts || _accountsError != null
                        ? null
                        : (value) {
                            setState(() {
                              _account = value;
                            });
                          },
                    validator: (value) =>
                        value == null ? 'Please choose an account' : null,
                  ),

                  const SizedBox(height: 20),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    maxLength: 255,
                    decoration: _decoration(
                      'Description (optional)',
                      Icons.notes_outlined,
                    ).copyWith(alignLabelWithHint: true),
                  ),

                  const SizedBox(height: 24),

                  // Save button
                  SizedBox(
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 3,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'SAVE EXPENSE',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
