import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/api_config.dart';
import '../models/expense.dart';
import '../services/auth_service.dart';
import '../services/expense_service.dart';
import '../utils/format.dart';
import '../widgets/spendwise_wave_background.dart';
import 'add_expense_screen.dart';
import 'budget_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';
import 'summary_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';

const _green = Color(0xFF08652A);
const _darkGreen = Color(0xFF03451E);
const _lightGreen = Color(0xFF45BE53);
const _ink = Color(0xFF10231C);
const _muted = Color(0xFF62736C);
const _background = Color(0xFFF8FAF8);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;

  // Dynamic username from the logged-in user's profile.
  String _firstName = 'there';

  String? _error;
  double _spent = 0;
  double? _budget;
  List<Expense> _expenses = [];
  Map<String, double> _categories = {};

  String get _month => monthKey(DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
    _loadUserName();
  }

  // Fetch the logged-in user's name from FastAPI.
  Future<void> _loadUserName() async {
    final token = AuthService.instance.accessToken;

    if (token == null || token.isEmpty) return;

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/auth/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final fullName = (data['full_name'] ?? '').toString().trim();

        if (!mounted) return;

        setState(() {
          _firstName = fullName.isEmpty
              ? 'there'
              : fullName.split(RegExp(r'\s+')).first;
        });
      }
    } catch (_) {
      // Keep the fallback greeting if the request fails.
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final service = ExpenseService.instance;

      final results = await Future.wait<Object?>([
        service.getTotalSpent(_month),
        service.getBudget(_month),
        service.getExpenses(month: _month),
        service.getCategoryTotals(_month),
      ]);

      if (!mounted) return;

      setState(() {
        _spent = results[0] as double;
        _budget = results[1] as double?;
        _expenses = results[2] as List<Expense>;
        _categories = results[3] as Map<String, double>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not load your expenses.';
        _loading = false;
      });
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

    if (mounted) {
      _load();
      _loadUserName();
    }
  }

  // Log out and delete the saved authentication token.
  Future<void> _logout() async {
    try {
      await AuthService.instance.logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not complete logout. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _surface({
    required Widget child,
    Color color = Colors.white,
    EdgeInsets padding = const EdgeInsets.all(16),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 17,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: SpendWiseWaveBackground()),
          SafeArea(
            child: Column(
              children: [
                _header(),
                Expanded(
                  child: RefreshIndicator(
                    color: _green,
                    onRefresh: () async {
                      await Future.wait([_load(), _loadUserName()]);
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 125),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _loading
                              ? const Padding(
                                  padding: EdgeInsets.all(70),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _green,
                                    ),
                                  ),
                                )
                              : _error != null
                              ? _errorView()
                              : _dashboardContent(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
      child: Row(
        children: [
          PopupMenuButton<String>(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded, color: _darkGreen, size: 29),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded),
                    SizedBox(width: 10),
                    Text('Log out'),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Image.asset(
            'assets/logo.png',
            height: 40,
            width: 40,
            errorBuilder: (_, error, stack) => const Icon(
              Icons.account_balance_wallet_rounded,
              color: _green,
              size: 35,
            ),
          ),
          const SizedBox(width: 6),
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Spend',
                  style: TextStyle(color: _ink),
                ),
                TextSpan(
                  text: 'Wise',
                  style: TextStyle(color: _lightGreen),
                ),
              ],
            ),
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
          ),
          const Spacer(),
          IconButton.filledTonal(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _darkGreen,
            ),
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
    );
  }

  Widget _errorView() {
    return Column(
      children: [
        const SizedBox(height: 70),
        const Icon(Icons.cloud_off_outlined, color: _green, size: 48),
        const SizedBox(height: 12),
        Text(_error!),
        TextButton(onPressed: _load, child: const Text('Try again')),
      ],
    );
  }

  Widget _dashboardContent() {
    final remaining = _budget == null ? null : _budget! - _spent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _greeting(),
        const SizedBox(height: 19),
        _spendingCard(),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _miniCard(
                title: 'Monthly Budget',
                value: _budget == null ? 'Not set' : formatUgx(_budget!),
                icon: Icons.account_balance_wallet_rounded,
                tint: const Color(0xFFDFF9E7),
                iconColor: _green,
                onTap: () => _open(const BudgetScreen()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _miniCard(
                title: 'Remaining',
                value: remaining == null ? 'Not set' : formatUgx(remaining),
                icon: Icons.track_changes_rounded,
                tint: const Color(0xFFFFEEE4),
                iconColor: const Color(0xFFFF622F),
                onTap: () => _open(const BudgetScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _sectionHeading(
          'Spending Overview',
          'This Month',
          () => _open(const SummaryScreen()),
        ),
        const SizedBox(height: 17),
        _spendingOverview(),
        const SizedBox(height: 27),
        _sectionHeading(
          'Recent Expenses',
          'View All  →',
          () => _open(const HistoryScreen()),
        ),
        const SizedBox(height: 13),
        _recentExpenses(),
      ],
    );
  }

  Widget _greeting() {
    return Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            color: Color(0xFFDCF3E2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.person_rounded, size: 37, color: _darkGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $_firstName 👋',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Track, manage and control your expenses',
                style: TextStyle(fontSize: 12, color: _muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _spendingCard() {
    return GestureDetector(
      onTap: () => _open(const SummaryScreen()),
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF39BB3D), Color(0xFF08762C), Color(0xFF00441D)],
          ),
          borderRadius: BorderRadius.circular(27),
          boxShadow: [
            BoxShadow(
              color: _darkGreen.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -40,
              top: -65,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 5,
              child: Opacity(
                opacity: 0.95,
                child: Image.asset(
                  'assets/logo.png',
                  height: 125,
                  width: 125,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, stack) => const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Color(0xFFB5F2B7),
                    size: 110,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'This Month Spent',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 13),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatUgx(_spent),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Your monthly spending overview',
                    style: TextStyle(color: Color(0xFFE0F5D5), fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniCard({
    required String title,
    required String value,
    required IconData icon,
    required Color tint,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: _surface(
        color: tint,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 23),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, String action, VoidCallback onTap) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: _ink,
              letterSpacing: -0.5,
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            action,
            style: const TextStyle(
              color: _green,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':
      case 'food & drinks':
        return const Color(0xFF40C94A);
      case 'transport':
        return const Color(0xFF2386F5);
      case 'airtime':
      case 'data':
        return const Color(0xFFFF9C1A);
      case 'shopping':
      case 'clothing':
        return const Color(0xFF8753FF);
      case 'accommodation':
        return const Color(0xFFFFC12E);
      default:
        return const Color(0xFF9B75E9);
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
      case 'food & drinks':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'airtime':
      case 'data':
        return Icons.phone_android_rounded;
      case 'shopping':
      case 'clothing':
        return Icons.shopping_cart_rounded;
      case 'accommodation':
        return Icons.home_rounded;
      default:
        return Icons.more_horiz_rounded;
    }
  }

  Widget _spendingOverview() {
    final entries =
        _categories.entries.where((entry) => entry.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return _surface(
        child: const SizedBox(
          height: 150,
          child: Center(
            child: Text(
              'No spending data for this month yet.',
              style: TextStyle(color: _muted),
            ),
          ),
        ),
      );
    }

    final total = entries.fold<double>(0, (sum, entry) => sum + entry.value);

    return _surface(
      padding: const EdgeInsets.all(13),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 330;

          final chart = SizedBox(
            width: compact ? 130 : 145,
            height: compact ? 130 : 145,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(compact ? 130 : 145),
                  painter: _DonutPainter(
                    values: entries.map((entry) => entry.value).toList(),
                    colors: entries
                        .map((entry) => _categoryColor(entry.key))
                        .toList(),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'UGX',
                      style: TextStyle(fontSize: 12, color: _muted),
                    ),
                    Text(
                      _compactAmount(total),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );

          final legend = Column(
            children: [
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(
                        _categoryIcon(entry.key),
                        color: _categoryColor(entry.key),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          entry.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: _ink),
                        ),
                      ),
                      Text(
                        '${(entry.value / total * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _darkGreen,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );

          return Row(
            children: [
              chart,
              const SizedBox(width: 12),
              Expanded(child: legend),
            ],
          );
        },
      ),
    );
  }

  String _compactAmount(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M';
    }

    if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K';
    }

    return amount.toStringAsFixed(0);
  }

  Widget _recentExpenses() {
    if (_expenses.isEmpty) {
      return _surface(
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Center(
            child: Text(
              'No expenses yet. Tap + to add one.',
              style: TextStyle(color: _muted),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final expense in _expenses.take(2)) ...[
          _expenseRow(expense),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _expenseRow(Expense expense) {
    final title = expense.description.trim().isEmpty
        ? expense.category
        : expense.description;

    final now = DateTime.now();

    final isToday =
        expense.date.year == now.year &&
        expense.date.month == now.month &&
        expense.date.day == now.day;

    final dateText = isToday
        ? 'Today'
        : '${expense.date.day}/${expense.date.month}/${expense.date.year}';

    final hour = expense.date.hour % 12 == 0 ? 12 : expense.date.hour % 12;

    final minute = expense.date.minute.toString().padLeft(2, '0');

    final period = expense.date.hour >= 12 ? 'PM' : 'AM';

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _open(const HistoryScreen()),
      child: _surface(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFDDF8E2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _categoryIcon(expense.category),
                color: _green,
                size: 23,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dateText, $hour:$minute $period',
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '- ${formatUgx(expense.amount)}',
                  style: const TextStyle(
                    color: Color(0xFFE51C23),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavigation() {
    Widget item(
      IconData icon,
      String label,
      VoidCallback onTap, {
      bool selected = false,
    }) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: selected ? _green : _muted, size: 25),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? _green : _muted,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 0, 13, 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(29),
            boxShadow: [
              BoxShadow(
                color: _darkGreen.withValues(alpha: 0.15),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(
            height: 72,
            child: Row(
              children: [
                item(Icons.home_rounded, 'Home', () {}, selected: true),
                item(
                  Icons.bar_chart_rounded,
                  'Expenses',
                  () => _open(const HistoryScreen()),
                ),
                Expanded(
                  child: Transform.translate(
                    offset: const Offset(0, -15),
                    child: Center(
                      child: Material(
                        elevation: 7,
                        shadowColor: _green,
                        color: _green,
                        shape: const CircleBorder(
                          side: BorderSide(color: Colors.white, width: 3),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _open(const AddExpenseScreen()),
                          child: const SizedBox(
                            width: 66,
                            height: 66,
                            child: Icon(
                              Icons.add_rounded,
                              size: 35,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                item(
                  Icons.account_balance_wallet_outlined,
                  'Budget',
                  () => _open(const BudgetScreen()),
                ),
                item(
                  Icons.person_outline_rounded,
                  'Profile',
                  () => _open(const ProfileScreen()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  const _DonutPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, value) => sum + value);

    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);

    final radius = math.min(size.width, size.height) / 2 - 10;

    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 23
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    double start = -math.pi / 2;

    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;

      paint.color = colors[i % colors.length];

      canvas.drawArc(rect, start, math.max(0.0, sweep - 0.018), false, paint);

      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return !identical(oldDelegate.values, values) ||
        !identical(oldDelegate.colors, colors);
  }
}
