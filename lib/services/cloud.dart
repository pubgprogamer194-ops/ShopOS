import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';

/// Optional cloud layer. ShopOS is fully usable on-device; when the build is
/// compiled with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
/// this adds Google sign-in, a shared team chat room and cross-device sync.
class Cloud {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String redirectTo = 'io.supabase.shopos://login-callback';

  static bool _ready = false;
  static RealtimeChannel? _chatChannel;

  static bool get configured => url.isNotEmpty && anonKey.isNotEmpty;
  static bool get ready => _ready;
  static SupabaseClient? get client => _ready ? Supabase.instance.client : null;

  static Future<void> init() async {
    if (!configured) return;
    try {
      await Supabase.initialize(
        url: url,
        anonKey: anonKey,
        authOptions: const FlutterAuthClientOptions(autoRefreshToken: true),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// Reads the signed-in Supabase user, if a session survived a restart.
  static Account? currentAccount() {
    final user = client?.auth.currentUser;
    if (user == null) return null;
    return Account(
      id: 'sb-${user.id}',
      name: (user.userMetadata?['full_name'] as String?) ??
          (user.userMetadata?['name'] as String?) ??
          user.email?.split('@').first ??
          'Shopkeeper',
      email: user.email ?? '',
      provider: 'google',
      hue: 152,
    );
  }

  /// Opens Google's consent screen in the browser and returns the new session
  /// user when the redirect lands back in the app.
  static Future<Account?> signInWithGoogle() async {
    final supabase = client;
    if (supabase == null) throw const CloudUnavailable();
    final launched = await supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirectTo,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
    if (!launched) throw const CloudUnavailable();
    final user = supabase.auth.currentUser;
    if (user == null) return null;
    return currentAccount();
  }

  /// A device claims the first shop its Google account belongs to, so a second
  /// device joins the same chat and data instead of creating its own.
  static Future<String?> resolveShopId(String localShopId) async {
    final supabase = client;
    if (supabase == null) return null;
    try {
      final rows = await supabase.from('shopos_members').select('shop_id').limit(1);
      if (rows.isNotEmpty) return rows.first['shop_id'] as String?;
    } catch (_) {}
    try {
      final joined = await supabase.rpc('shopos_join', params: {'p_shop': localShopId});
      return joined as String?;
    } catch (_) {}
    return null;
  }

  static Future<void> signOut() async {
    try {
      await client?.auth.signOut();
    } catch (_) {}
  }

  static void listenAuth(void Function(Account account) onSignedIn) {
    try {
      client?.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn && state.session?.user != null) {
          final account = currentAccount();
          if (account != null) onSignedIn(account);
        }
      });
    } catch (_) {}
  }

  static Future<void> upsert(String table, Map<String, dynamic> row) async {
    try {
      await client?.from(table).upsert(row);
    } catch (_) {}
  }

  static Future<void> remove(String table, String id) async {
    try {
      await client?.from(table).delete().eq('id', id);
    } catch (_) {}
  }

  static Future<List<Map<String, dynamic>>> pull(String table, {int limit = 300}) async {
    try {
      final rows = await client?.from(table).select().order('created_at').limit(limit);
      return (rows ?? const []).cast<Map<String, dynamic>>();
    } catch (_) {
      return const [];
    }
  }

  /// Uploads an attachment so other devices can see it. Returns a public URL, or
  /// the original local path when storage is unavailable.
  static Future<String> uploadMedia(String localPath, Uint8List bytes, String extension) async {
    final supabase = client;
    if (supabase == null) return localPath;
    try {
      final object = '${DateTime.now().millisecondsSinceEpoch}.$extension';
      await supabase.storage
          .from('shopos-media')
          .uploadBinary(object, bytes, fileOptions: const FileOptions(upsert: true));
      return supabase.storage.from('shopos-media').getPublicUrl(object);
    } catch (_) {
      return localPath;
    }
  }

  static void subscribeChat(String shopId, void Function(ChatMessage message) onMessage) {
    final supabase = client;
    if (supabase == null) return;
    try {
      _chatChannel?.unsubscribe();
      _chatChannel = supabase
          .channel('shopos-chat-$shopId')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'shopos_messages',
            filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'shop_id', value: shopId),
            callback: (payload) {
              final row = payload.newRecord;
              onMessage(
                ChatMessage(
                  id: row['id'] as String,
                  authorId: (row['author_id'] ?? '') as String,
                  authorName: (row['author_name'] ?? '') as String,
                  kind: MessageKind.values[((row['kind'] as num?) ?? 0).toInt().clamp(0, 3)],
                  text: (row['text'] ?? '') as String,
                  mediaPath: (row['media_path'] ?? '') as String,
                  seconds: ((row['seconds'] as num?) ?? 0).toInt(),
                  createdAt:
                      DateTime.tryParse((row['created_at'] ?? '') as String) ?? DateTime.now(),
                ),
              );
            },
          )
          .subscribe();
    } catch (_) {}
  }

  static Future<void> dispose() async {
    try {
      await _chatChannel?.unsubscribe();
    } catch (_) {}
  }
}

class CloudUnavailable implements Exception {
  const CloudUnavailable();
  @override
  String toString() => 'Cloud backend is not configured';
}
