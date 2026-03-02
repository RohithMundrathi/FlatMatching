import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  User? _user;
  Map<String, dynamic>? _agentData;
  bool _isLoading = true;

  User? get user => _user;
  Map<String, dynamic>? get agentData => _agentData;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null && _agentData != null;
  bool get isAdmin => _agentData?['role'] == 'admin';

  String get agentName => _agentData?['name'] ?? 'User';
  String get agentEmail => _user?.email ?? '';
  String? get agentRole => _agentData?['role'];

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Attempt to restore session. This can throw or time out if the stored
      // session belongs to a different/deleted Supabase project.
      _user = _supabase.auth.currentUser;

      if (_user != null) {
        await _fetchAgentData();
      }
    } on AuthException catch (e) {
      // Stale / invalid session (e.g. refresh token from a different project).
      // Clear it so the user can log in fresh.
      debugPrint('AuthProvider._init: clearing stale session – ${e.message}');
      await _supabase.auth.signOut();
      _user = null;
      _agentData = null;
    } catch (e) {
      // Network timeout or any other unexpected error during init.
      // Don't crash; just boot into an unauthenticated state.
      debugPrint('AuthProvider._init: unexpected error, clearing session – $e');
      try {
        await _supabase.auth.signOut();
      } catch (_) {}
      _user = null;
      _agentData = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    // Listen for subsequent auth state changes (login / logout).
    _supabase.auth.onAuthStateChange.listen((data) async {
      final session = data.session;
      _user = session?.user;

      if (_user != null) {
        await _fetchAgentData();
      } else {
        _agentData = null;
      }
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> _fetchAgentData() async {
    if (_user == null) return;

    final agentId = _user!.userMetadata?['agent_id'] ??
        _user!.appMetadata['agent_id'] ??
        _user!.id;

    // Let network/auth exceptions bubble up — callers decide how to handle.
    final data = await _supabase
        .from('agents')
        .select('id, name, role, metadata')
        .eq('id', agentId)
        .maybeSingle();

    if (data == null) {
      // Authenticated with Supabase but not registered as an agent.
      debugPrint('AuthProvider: user is not an agent – signing out.');
      await signOut();
    } else {
      _agentData = data;
    }
  }

  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        _user = response.user;
        await _fetchAgentData();
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow; // Let LoginPage catch and display the error.
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    _user = null;
    _agentData = null;
    notifyListeners();
  }
}
