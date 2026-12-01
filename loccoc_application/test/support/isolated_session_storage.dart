import 'package:loccoc_application/core/storage/session_storage.dart';

class IsolatedSessionStorage extends SessionStorage {
  String? _accessToken;
  String? _refreshToken;
  int? _userId;
  String? _username;
  String? _displayName;
  bool _requiresTerms = false;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required int userId,
    required String username,
    required String displayName,
    required bool requiresTerms,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _userId = userId;
    _username = username;
    _displayName = displayName;
    _requiresTerms = requiresTerms;
  }

  @override
  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<void> setTermsAccepted() async {
    _requiresTerms = false;
  }

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<int?> getUserId() async => _userId;

  @override
  Future<String?> getUsername() async => _username;

  @override
  Future<String?> getDisplayName() async => _displayName;

  @override
  Future<bool> getRequiresTerms() async => _requiresTerms;

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    _userId = null;
    _username = null;
    _displayName = null;
    _requiresTerms = false;
  }
}
