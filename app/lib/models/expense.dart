class Expense {
  final int? id; // null until the expense is saved
  final double amount;
  final String category;
  final String account;
  final DateTime date;
  final String description;

  const Expense({
    this.id,
    required this.amount,
    required this.category,
    required this.account,
    required this.date,
    this.description = '',
  });

  // TODO: add fromJson and toJson when the API is connected
}
