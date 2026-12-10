import 'package:flutter/material.dart';

import '../models/expense_category.dart';
import '../services/expense_service.dart';
import '../utils/constants.dart';
import '../utils/format.dart';
import '../widgets/state_views.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final DateTime _now = DateTime.now();

  bool _isLoading = true;
  String? _error;
  double _monthTotal = 0;
  List<MapEntry<String, double>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final totals =
          await ExpenseService.instance.getCategoryTotals(monthKey(_now));
      final rows = totals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final total = totals.values.fold<double>(0, (sum, v) => sum + v);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _monthTotal = total;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load the summary. Check your connection and try again.';
        _isLoading = false;
      });
    }
  }

  Widget _categoryRow(String name, double total) {
    final category = ExpenseCategory.byName(name);
    final share = _monthTotal == 0 ? 0.0 : total / _monthTotal;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(category.icon, color: category.color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${(share * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 12,
              backgroundColor: Colors.grey.shade200,
              color: category.color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatUgx(total),
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_rows.isEmpty) {
      return const EmptyView(
        icon: Icons.pie_chart_outline,
        message: 'No expenses recorded this month.',
      );
    }

    return ListView(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            color: kPrimaryGreen,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THIS MONTH  |  ${formatMonth(_now).toUpperCase()}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                formatUgx(_monthTotal),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        for (final row in _rows) _categoryRow(row.key, row.value),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Summary',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: kPrimaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }
}
