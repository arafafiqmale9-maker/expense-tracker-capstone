import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_service.dart';

class MoneyAccount {
  final int id;
  final String name;

  const MoneyAccount({required this.id, required this.name});

  factory MoneyAccount.fromJson(Map<String, dynamic> json) {
    return MoneyAccount(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
    );
  }
}

class AccountService {
  AccountService._();

  static final AccountService instance = AccountService._();

  Future<List<MoneyAccount>> getAccounts() async {
    final token = AuthService.instance.accessToken;

    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/accounts/'),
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
      throw Exception('Could not load accounts (${response.statusCode}).');
    }

    final data = jsonDecode(response.body) as List<dynamic>;

    return data
        .map((item) => MoneyAccount.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
