import 'package:supabase_flutter/supabase_flutter.dart';

enum InquiryActionStatus { sent, canceled, needsAuth, invalidMessage, failed }

class InquiryActionResult {
  const InquiryActionResult({required this.status, this.error});

  final InquiryActionStatus status;
  final Object? error;
}

class InquiryService {
  const InquiryService(this._client);

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  Future<InquiryActionResult> sendInquiry({
    required String craftId,
    required String message,
    String? budget,
  }) async {
    final userId = _userId;
    if (userId == null) {
      return const InquiryActionResult(status: InquiryActionStatus.needsAuth);
    }

    final cleanMessage = message.trim();
    if (cleanMessage.isEmpty) {
      return const InquiryActionResult(
        status: InquiryActionStatus.invalidMessage,
      );
    }

    final budgetText = budget?.trim() ?? '';
    final payload = budgetText.isNotEmpty
        ? '$cleanMessage\n\nBudget: PHP $budgetText'
        : cleanMessage;

    try {
      await _client.from('inquiries').insert({
        'user_id': userId,
        'craft_id': craftId,
        'message': payload,
      });
      return const InquiryActionResult(status: InquiryActionStatus.sent);
    } catch (error) {
      return InquiryActionResult(status: InquiryActionStatus.failed, error: error);
    }
  }

  Future<InquiryActionResult> cancelInquiry(String inquiryId) async {
    final userId = _userId;
    if (userId == null) {
      return const InquiryActionResult(status: InquiryActionStatus.needsAuth);
    }

    try {
      await _client
          .from('inquiries')
          .delete()
          .eq('id', inquiryId)
          .eq('user_id', userId);
      return const InquiryActionResult(status: InquiryActionStatus.canceled);
    } catch (error) {
      return InquiryActionResult(status: InquiryActionStatus.failed, error: error);
    }
  }

  Future<List<Map<String, dynamic>>> fetchUserInquiries() async {
    final userId = _userId;
    if (userId == null) {
      return const <Map<String, dynamic>>[];
    }

    try {
      final response = await _client
          .from('inquiries')
          .select(
            'id, craft_id, message, created_at, crafts(id, name, material, status, image_urls, artisans(name, community, region))',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (_) {
      // Fallback for projects where PostgREST relationships are not configured.
      final rawInquiries = await _client
          .from('inquiries')
          .select('id, craft_id, message, created_at')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final inquiries = List<Map<String, dynamic>>.from(rawInquiries);
      final craftIds = inquiries
          .map((row) => row['craft_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      if (craftIds.isEmpty) {
        return inquiries;
      }

      final rawCrafts = await _client
          .from('crafts')
          .select('id, name, material, status, image_urls')
          .inFilter('id', craftIds);

      final craftRows = List<Map<String, dynamic>>.from(rawCrafts);
      final byId = <String, Map<String, dynamic>>{};
      for (final craft in craftRows) {
        final id = craft['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          byId[id] = craft;
        }
      }

      return inquiries.map((row) {
        final craftId = row['craft_id']?.toString() ?? '';
        final next = Map<String, dynamic>.from(row);
        if (byId.containsKey(craftId)) {
          next['crafts'] = byId[craftId];
        }
        return next;
      }).toList();
    }
  }

  Future<List<Map<String, dynamic>>> fetchCraftOptions() async {
    final response = await _client
        .from('crafts')
        .select('id, name, material, status')
        .order('created_at', ascending: false)
        .limit(60);

    return List<Map<String, dynamic>>.from(response);
  }
}
