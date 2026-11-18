import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_service.dart';

class ExpenseCategoryOption {
  final int id;
  final String name;

  const ExpenseCategoryOption({required this.id, required this.name});

  factory ExpenseCategoryOption.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryOption(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
    );
  }
}

class CategoryService {
  CategoryService._();

  static final CategoryService instance = CategoryService._();

  Future<List<ExpenseCategoryOption>> getCategories() async {
    final token = AuthService.instance.accessToken;

    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/categories/'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode != 200) {
      throw Exception('Could not load categories (${response.statusCode}).');
    }

    final data = jsonDecode(response.body) as List<dynamic>;

    return data
        .map(
          (item) =>
              ExpenseCategoryOption.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }
}
