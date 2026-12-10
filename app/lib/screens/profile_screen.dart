import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/api_config.dart';
import '../services/auth_service.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _primaryGreen = Color(0xFF16834A);

  bool _isLoading = true;
  String? _errorMessage;

  String _fullName = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = AuthService.instance.accessToken;

      if (token == null || token.isEmpty) {
        throw Exception('Please log in to view your profile.');
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/auth/me');

      final response = await http
          .get(
            uri,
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
        throw Exception(
          'Unable to load profile (HTTP ${response.statusCode}).',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        throw const FormatException('Invalid profile response.');
      }

      final fullName = data['full_name'];
      final email = data['email'];

      if (fullName is! String || email is! String) {
        throw const FormatException(
          'The server returned incomplete profile details.',
        );
      }

      if (!mounted) return;

      setState(() {
        _fullName = fullName;
        _email = email;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _updateProfile({
    required String fullName,
    required String email,
  }) async {
    final token = AuthService.instance.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    final response = await http
        .put(
          Uri.parse('${ApiConfig.baseUrl}/auth/me'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'full_name': fullName, 'email': email}),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      return;
    }

    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode == 409) {
      throw Exception('This email address is already registered.');
    }

    if (response.statusCode == 422) {
      throw Exception('Please check your name and email address.');
    }

    throw Exception('Unable to update profile (HTTP ${response.statusCode}).');
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          fullName: _fullName,
          email: _email,
          onSave: _updateProfile,
        ),
      ),
    );

    if (!mounted || updated != true) return;

    // Retrieve the saved details from the backend.
    await _loadProfile();

    if (!mounted || _errorMessage != null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully!'),
        backgroundColor: _primaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1B2B22),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: _isLoading ? null : _loadProfile,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: _primaryGreen),
              )
            : _errorMessage != null
            ? _buildErrorState()
            : _buildProfileContent(),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 52, color: Colors.redAccent),
            const SizedBox(height: 16),
            const Text(
              'Unable to load your profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadProfile,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),

        // Profile avatar
        const Center(
          child: CircleAvatar(
            radius: 48,
            backgroundColor: Color(0xFFE1F3E8),
            child: Icon(Icons.person_rounded, size: 52, color: _primaryGreen),
          ),
        ),

        const SizedBox(height: 16),

        Center(
          child: Text(
            _fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 6),

        const Center(
          child: Text(
            'Your SpendWise account',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ),

        const SizedBox(height: 32),

        const Text(
          'PERSONAL INFORMATION',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 1,
          ),
        ),

        const SizedBox(height: 12),

        _profileTile(
          icon: Icons.badge_outlined,
          title: 'Full Name',
          subtitle: _fullName,
        ),

        _profileTile(
          icon: Icons.email_outlined,
          title: 'Email Address',
          subtitle: _email,
        ),

        const SizedBox(height: 28),

        const Text(
          'ACCOUNT SETTINGS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 1,
          ),
        ),

        const SizedBox(height: 12),

        _actionTile(
          context,
          icon: Icons.edit_outlined,
          title: 'Edit Profile',
          subtitle: 'Update your personal information',
          onTap: _openEditProfile,
        ),

        _actionTile(
          context,
          icon: Icons.lock_outline,
          title: 'Change Password',
          subtitle: 'Update your account password',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
            );
          },
        ),

        const SizedBox(height: 30),

        const Center(
          child: Text(
            'SpendWise • Manage your money wisely',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _profileTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: _primaryGreen),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }

  Widget _actionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: _primaryGreen),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap:
            onTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$title will be connected soon')),
              );
            },
      ),
    );
  }
}
