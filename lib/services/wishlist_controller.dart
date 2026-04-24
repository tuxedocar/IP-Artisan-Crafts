import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum WishlistActionStatus { added, removed, needsAuth, failed }

class WishlistActionResult {
  const WishlistActionResult({required this.status, this.error});

  final WishlistActionStatus status;
  final Object? error;
}

class WishlistController extends ChangeNotifier {
  WishlistController(this._client) {
    _activeUserId = _client.auth.currentUser?.id;
    _authSubscription = _client.auth.onAuthStateChange.listen(
      (authState) {
        final nextUserId = authState.session?.user.id;
        if (nextUserId == _activeUserId) {
          return;
        }

        _activeUserId = nextUserId;
        _ids.clear();
        _loaded = false;
        notifyListeners();
        refresh();
      },
      onError: (error, stackTrace) {
        if (error is AuthException &&
            error.message.toLowerCase().contains(
              'code verifier could not be found in local storage',
            )) {
          return;
        }
        debugPrint('Wishlist auth listener error: $error');
      },
    );

    refresh();
  }

  final SupabaseClient _client;
  final Set<String> _ids = <String>{};
  bool _isLoading = false;
  bool _loaded = false;
  String? _activeUserId;
  StreamSubscription<AuthState>? _authSubscription;

  bool get isLoading => _isLoading;
  Set<String> get ids => Set<String>.unmodifiable(_ids);

  bool isWishlisted(String craftId) => _ids.contains(craftId);

  Future<void> refresh() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final userId = _activeUserId;
      if (userId == null) {
        _ids.clear();
        _loaded = true;
        return;
      }

      final response = await _client
          .from('wishlists')
          .select('craft_id')
          .eq('user_id', userId);

      final rows = List<Map<String, dynamic>>.from(response);
      _ids
        ..clear()
        ..addAll(
          rows
              .map((row) => row['craft_id']?.toString() ?? '')
              .where((id) => id.isNotEmpty),
        );

      _loaded = true;
    } catch (error) {
      debugPrint('Wishlist refresh failed: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> ensureLoaded() async {
    if (_loaded) {
      return;
    }
    await refresh();
  }

  Future<WishlistActionResult> toggle(String craftId) async {
    final userId = _activeUserId;
    if (userId == null) {
      return const WishlistActionResult(status: WishlistActionStatus.needsAuth);
    }

    final alreadySaved = _ids.contains(craftId);
    try {
      if (alreadySaved) {
        await _client
            .from('wishlists')
            .delete()
            .eq('user_id', userId)
            .eq('craft_id', craftId);
        _ids.remove(craftId);
        notifyListeners();
        return const WishlistActionResult(status: WishlistActionStatus.removed);
      }

      await _client.from('wishlists').upsert(
        {'user_id': userId, 'craft_id': craftId},
        onConflict: 'user_id,craft_id',
      );
      _ids.add(craftId);
      notifyListeners();
      return const WishlistActionResult(status: WishlistActionStatus.added);
    } catch (error) {
      return WishlistActionResult(
        status: WishlistActionStatus.failed,
        error: error,
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchWishlistedCrafts() async {
    await ensureLoaded();
    if (_ids.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    final response = await _client
        .from('crafts')
        .select(
          'id, name, material, price, description, image_urls, status, artisan_id, artisans(id, name, community, region, story, photo_url)',
        )
        .inFilter('id', _ids.toList())
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
