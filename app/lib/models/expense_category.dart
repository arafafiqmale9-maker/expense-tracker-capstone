import 'package:flutter/material.dart';

class ExpenseCategory {
  final String name;
  final IconData icon;
  final Color color;

  const ExpenseCategory(this.name, this.icon, this.color);

  // TODO: the names must match the rows of the categories table in the database
  static const List<ExpenseCategory> all = [
    ExpenseCategory('Food', Icons.restaurant, Color(0xFFEF6C00)),
    ExpenseCategory('Transport', Icons.two_wheeler, Color(0xFF1565C0)),
    ExpenseCategory('Airtime', Icons.phone_android, Color(0xFF6A1B9A)),
    ExpenseCategory('Accommodation', Icons.home_outlined, Color(0xFF00695C)),
    ExpenseCategory('Data', Icons.wifi, Color(0xFF0097A7)),
    ExpenseCategory('Clothing', Icons.checkroom, Color(0xFFAD1457)),
  ];

  static ExpenseCategory byName(String name) =>
      all.firstWhere((c) => c.name == name, orElse: () => all.first);
}
