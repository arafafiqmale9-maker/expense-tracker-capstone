import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/api_config.dart';
import '../services/auth_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color green = Color(0xFF16834A);
  static const Color background = Color(0xFFF5F7F6);

  bool _isLoading = true;
  String? _error;

  List<Map<String, dynamic>> _notifications = [];
  int _activeCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  Future<http.Response> _get(String path) async {
    final token = AuthService.instance.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    try {
      return await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw Exception('Unable to contact the server. Check your connection.');
    }
  }

  void _checkResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode == 404 || response.statusCode == 405) {
      throw Exception('Notifications are not available on the server.');
    }

    throw Exception('Request failed (HTTP ${response.statusCode}).');
  }

  Future<void> _loadNotifications() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final responses = await Future.wait([
        _get('/notifications/'),
        _get('/notifications/unread-count'),
      ]);

      final notificationsResponse = responses[0];
      final countResponse = responses[1];

      _checkResponse(notificationsResponse);
      _checkResponse(countResponse);

      final decodedNotifications = jsonDecode(notificationsResponse.body);

      final decodedCount = jsonDecode(countResponse.body);

      if (decodedNotifications is! List) {
        throw Exception('Unexpected notifications response format.');
      }

      if (decodedCount is! Map<String, dynamic>) {
        throw Exception('Unexpected notification count format.');
      }

      final items = decodedNotifications.map<Map<String, dynamic>>((item) {
        if (item is! Map) {
          throw Exception('Invalid notification data.');
        }

        return Map<String, dynamic>.from(item);
      }).toList();

      final countValue = decodedCount['active_count'];

      if (countValue is! int || countValue < 0) {
        throw Exception('Invalid active notification count.');
      }

      if (!mounted) return;

      setState(() {
        _notifications = items;
        _activeCount = countValue;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = _message(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _notificationTitle(Map<String, dynamic> notification) {
    return notification['title']?.toString() ?? 'Budget Alert';
  }

  String _notificationBody(Map<String, dynamic> notification) {
    return notification['message']?.toString() ?? '';
  }

  String _notificationLevel(Map<String, dynamic> notification) {
    // The exact severity field will be confirmed
    // when the backend returns a non-empty alert.
    return (notification['level'] ??
            notification['severity'] ??
            notification['type'] ??
            '')
        .toString()
        .toLowerCase();
  }

  Color _alertColor(Map<String, dynamic> notification) {
    final level = _notificationLevel(notification);

    if (level.contains('danger') ||
        level.contains('exceed') ||
        level.contains('over')) {
      return Colors.red.shade700;
    }

    if (level.contains('warning') || level.contains('limit')) {
      return Colors.orange.shade800;
    }

    return green;
  }

  IconData _alertIcon(Map<String, dynamic> notification) {
    final level = _notificationLevel(notification);

    if (level.contains('danger') ||
        level.contains('exceed') ||
        level.contains('over')) {
      return Icons.error_outline_rounded;
    }

    if (level.contains('warning') || level.contains('limit')) {
      return Icons.warning_amber_rounded;
    }

    return Icons.notifications_active_outlined;
  }

  Widget _notificationCard(Map<String, dynamic> notification) {
    final color = _alertColor(notification);

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.18)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(_alertIcon(notification), color: color),
        ),
        title: Text(
          _notificationTitle(notification),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_notificationBody(notification)),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.notifications_none_rounded, size: 76, color: green),
          const SizedBox(height: 16),
          const Text(
            'No Active Budget Alerts',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your spending and budget alerts '
            'will appear here when you approach '
            'or exceed a budget limit.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 18),
          TextButton.icon(
            onPressed: _loadNotifications,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
            style: TextButton.styleFrom(foregroundColor: green),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _loadNotifications,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1B2B22),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadNotifications,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: green))
          : _error != null
          ? _errorState()
          : _notifications.isEmpty
          ? _emptyState()
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    '$_activeCount active budget alert(s)',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final notification in _notifications)
                    _notificationCard(notification),
                ],
              ),
            ),
    );
  }
}
