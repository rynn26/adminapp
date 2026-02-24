import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logging/app_logger.dart';

/// Widget wrapper that enforces authentication on protected pages.
///
/// Wraps any page that requires the user to be logged in. If the session
/// is missing or expired, automatically redirects to the login page.
///
/// Optionally checks role-based access and shows an unauthorized message.
///
/// Usage:
/// ```dart
/// AuthGuardWidget(
///   requiredRoles: ['super_admin', 'admin'],
///   currentUserRole: currentUserProfile?.role,
///   child: SomeProtectedPage(),
/// )
/// ```
class AuthGuardWidget extends StatefulWidget {
  final Widget child;
  final List<String>? requiredRoles;
  final String? currentUserRole;

  const AuthGuardWidget({
    super.key,
    required this.child,
    this.requiredRoles,
    this.currentUserRole,
  });

  @override
  State<AuthGuardWidget> createState() => _AuthGuardWidgetState();
}

class _AuthGuardWidgetState extends State<AuthGuardWidget> {
  late final Stream<AuthState> _authStateStream;

  @override
  void initState() {
    super.initState();
    _authStateStream = Supabase.instance.client.auth.onAuthStateChange;

    // Listen for auth state changes (logout, token refresh failure, etc.)
    _authStateStream.listen((authState) {
      if (authState.event == AuthChangeEvent.signedOut ||
          authState.event == AuthChangeEvent.tokenRefreshed &&
              authState.session == null) {
        _redirectToLogin();
      }
    });
  }

  void _redirectToLogin() {
    if (!mounted) return;
    AppLogger.info('Session expired or signed out, redirecting to login',
        tag: 'AuthGuardWidget');

    // Use pushAndRemoveUntil to clear the navigation stack
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  bool get _isAuthenticated {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return false;

    final expiresAt = session.expiresAt;
    if (expiresAt != null) {
      final expiryDate =
          DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      if (DateTime.now().isAfter(expiryDate)) return false;
    }
    return true;
  }

  bool get _hasRequiredRole {
    if (widget.requiredRoles == null || widget.requiredRoles!.isEmpty) {
      return true;
    }
    return widget.currentUserRole != null &&
        widget.requiredRoles!.contains(widget.currentUserRole);
  }

  @override
  Widget build(BuildContext context) {
    // Check authentication
    if (!_isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _redirectToLogin();
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Check role authorization
    if (!_hasRequiredRole) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses Ditolak')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Anda tidak memiliki akses ke halaman ini.',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }

    return widget.child;
  }
}
