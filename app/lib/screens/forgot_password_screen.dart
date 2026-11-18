import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _codeController = TextEditingController();

  static const Color green = Color(0xFF16834A);
  static const Color background = Color(0xFFF5F7F6);

  bool _codeRequested = false;
  bool _isLoading = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  String? _requestedEmail;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  String _errorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? green : Colors.red,
      ),
    );
  }

  Future<void> _requestCode() async {
    if (_isLoading || _codeRequested) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final email = _emailController.text.trim();

      await AuthService.instance.requestPasswordReset(email: email);

      if (!mounted) return;

      setState(() {
        _codeRequested = true;
        _requestedEmail = email;
      });

      _showMessage('Verification code requested successfully.', success: true);
    } catch (error) {
      if (!mounted) return;

      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    if (_isLoading || !_codeRequested) return;

    if (!_formKey.currentState!.validate()) return;

    if (_requestedEmail != _emailController.text.trim()) {
      _showMessage(
        'The email address has changed. '
        'Please request a new code.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await AuthService.instance.resetPassword(
        resetToken: _codeController.text.trim(),
        newPassword: _passwordController.text,
      );

      if (!mounted) return;

      _showMessage(
        'Password reset successfully. Please log in.',
        success: true,
      );

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: green),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD8E4DC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback toggleVisibility,
    required bool isConfirmation,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isLoading,
      obscureText: obscure,
      decoration: _inputDecoration(
        label: label,
        icon: Icons.lock_outline,
        suffixIcon: IconButton(
          onPressed: toggleVisibility,
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          ),
        ),
      ),
      validator: (value) {
        final password = value ?? '';

        if (password.isEmpty) {
          return 'Please enter $label';
        }

        if (!isConfirmation && password.length < 6) {
          return 'Password must contain at least 6 characters';
        }

        if (isConfirmation && password != _passwordController.text) {
          return 'Passwords do not match';
        }

        return null;
      },
    );
  }

  Widget _actionButton({
    required String text,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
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
          'Password Recovery',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1B2B22),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CircleAvatar(
                      radius: 38,
                      backgroundColor: Color(0xFFE1F3E8),
                      child: Icon(
                        Icons.lock_reset_rounded,
                        size: 42,
                        color: green,
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Reset Password',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B2B22),
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Enter your account details '
                      'to create a new password.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 28),

                    TextFormField(
                      controller: _emailController,
                      enabled: !_isLoading && !_codeRequested,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration(
                        label: 'Email Address',
                        icon: Icons.email_outlined,
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';

                        if (email.isEmpty) {
                          return 'Please enter your email';
                        }

                        final emailPattern = RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        );

                        if (!emailPattern.hasMatch(email)) {
                          return 'Enter a valid email address';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _passwordField(
                      controller: _passwordController,
                      label: 'New Password',
                      obscure: _hidePassword,
                      isConfirmation: false,
                      toggleVisibility: () {
                        setState(() {
                          _hidePassword = !_hidePassword;
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    _passwordField(
                      controller: _confirmController,
                      label: 'Confirm New Password',
                      obscure: _hideConfirmPassword,
                      isConfirmation: true,
                      toggleVisibility: () {
                        setState(() {
                          _hideConfirmPassword = !_hideConfirmPassword;
                        });
                      },
                    ),

                    const SizedBox(height: 22),

                    if (!_codeRequested) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F3EB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.shield_outlined, color: green),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Verification is required '
                                'before resetting your password.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF27563B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      _actionButton(
                        text: 'Request Verification Code',
                        onPressed: _requestCode,
                      ),
                    ],

                    if (_codeRequested) ...[
                      TextFormField(
                        controller: _codeController,
                        enabled: !_isLoading,
                        decoration: _inputDecoration(
                          label: 'Verification Code',
                          icon: Icons.verified_user_outlined,
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Enter your verification code';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Enter the verification code '
                        'to confirm your password reset.',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),

                      const SizedBox(height: 22),

                      _actionButton(
                        text: 'Reset Password',
                        onPressed: _resetPassword,
                      ),

                      const SizedBox(height: 12),

                      TextButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                setState(() {
                                  _codeRequested = false;
                                  _requestedEmail = null;
                                  _codeController.clear();
                                });
                              },
                        child: const Text(
                          'Start Again',
                          style: TextStyle(color: green),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),

                    TextButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back to Login'),
                      style: TextButton.styleFrom(foregroundColor: green),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
