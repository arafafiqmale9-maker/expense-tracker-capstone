import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/expense_service.dart';
import '../utils/constants.dart';
import '../utils/format.dart';
import '../widgets/state_views.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _budgetController = TextEditingController();

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDeleting = false;

  String? _error;
  double? _budget;
  double _spent = 0;

  int _loadVersion = 0;

  String get _month => monthKey(_selectedMonth);

  bool get _isBusy => _isLoading || _isSaving || _isDeleting;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final version = ++_loadVersion;
    final selectedMonth = _month;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final service = ExpenseService.instance;

      final (budget, spent) = await (
        service.getBudget(selectedMonth),
        service.getTotalSpent(selectedMonth),
      ).wait;

      if (!mounted || version != _loadVersion) return;

      setState(() {
        _budget = budget;
        _spent = spent;

        _budgetController.text = budget == null
            ? ''
            : budget.round().toString();

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || version != _loadVersion) return;

      setState(() {
        _error =
            'Could not load your budget. '
            'Check your connection and try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _chooseMonth() async {
    if (_isBusy) return;

    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020, 1),
      lastDate: DateTime(2100, 12, 31),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'SELECT BUDGET MONTH',
    );

    if (!mounted || selected == null) return;

    final newMonth = DateTime(selected.year, selected.month);

    if (monthKey(newMonth) == _month) return;

    setState(() {
      _selectedMonth = newMonth;
      _budget = null;
      _spent = 0;
      _budgetController.clear();
    });

    await _load();
  }

  Future<void> _save() async {
    if (_isBusy) return;

    if (!_formKey.currentState!.validate()) return;

    final wasUpdating = _budget != null;
    final selectedMonth = _month;
    final amount = double.parse(_budgetController.text.trim());

    setState(() => _isSaving = true);

    try {
      await ExpenseService.instance.saveBudget(selectedMonth, amount);

      if (!mounted) return;

      setState(() {
        _budget = amount;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasUpdating
                ? 'Budget updated successfully'
                : 'Budget saved successfully',
          ),
        ),
      );

      await _load();
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save the budget. Please try again.'),
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    if (_isBusy || _budget == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Budget?'),
          content: Text(
            'Are you sure you want to delete the budget '
            'for ${formatMonth(_selectedMonth)}?\n\n'
            'Your recorded expenses will not be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    await _delete();
  }

  Future<void> _delete() async {
    if (_isBusy || _budget == null) return;

    final selectedMonth = _month;

    setState(() => _isDeleting = true);

    try {
      await ExpenseService.instance.deleteBudget(selectedMonth);

      if (!mounted) return;

      setState(() {
        _budget = null;
        _budgetController.clear();
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Budget deleted successfully')),
      );

      await _load();
    } catch (e) {
      if (!mounted) return;

      setState(() => _isDeleting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete the budget. Please try again.'),
        ),
      );
    }
  }

  Widget _progressSection(double budget) {
    final ratio = budget > 0 ? _spent / budget : 0.0;
    final remaining = budget - _spent;

    final Color barColor = ratio >= 1
        ? Colors.red
        : (ratio >= 0.8 ? Colors.orange : kPrimaryGreen);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Progress',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0).toDouble(),
            minHeight: 22,
            backgroundColor: Colors.grey.shade300,
            color: barColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${(ratio * 100).round()}% of the budget used',
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 24),
        Text(
          'Spent: ${formatUgx(_spent)}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Text(
          remaining >= 0
              ? 'Remaining: ${formatUgx(remaining)}'
              : 'Over budget by: ${formatUgx(-remaining)}',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: remaining >= 0 ? Colors.black87 : Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    final budget = _budget;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Select Month',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Month and year selector
          InkWell(
            onTap: _isBusy ? null : _chooseMonth,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    color: kPrimaryGreen,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      formatMonth(_selectedMonth),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: kPrimaryGreen),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _budgetController,
                  enabled: !_isBusy,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!_isBusy) _save();
                  },
                  decoration: InputDecoration(
                    labelText: 'Set budget (UGX)',
                    prefixIcon: const Icon(
                      Icons.account_balance_wallet_outlined,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';

                    if (text.isEmpty) {
                      return 'Please enter a budget amount';
                    }

                    final amount = double.tryParse(text);

                    if (amount == null || amount <= 0) {
                      return 'Budget must be greater than 0';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isBusy ? null : _save,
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
                        : Text(
                            budget == null ? 'SAVE BUDGET' : 'UPDATE BUDGET',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                  ),
                ),

                // Delete only appears for an existing budget.
                if (budget != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isBusy ? null : _confirmDelete,
                      icon: _isDeleting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline),
                      label: const Text(
                        'DELETE BUDGET',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 32),

          if (budget == null)
            Text(
              'No budget is set for '
              '${formatMonth(_selectedMonth)} yet. '
              'Enter an amount above and save it.',
              style: const TextStyle(color: Colors.black54, fontSize: 16),
            )
          else
            _progressSection(budget),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (_isLoading) {
      body = const LoadingView();
    } else if (_error != null) {
      body = ErrorView(message: _error!, onRetry: _load);
    } else {
      body = _buildContent();
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Budget',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: kPrimaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: Padding(padding: const EdgeInsets.all(16), child: body),
        ),
      ),
    );
  }
}
