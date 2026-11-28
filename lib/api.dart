import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'models.dart';

class ApiException implements Exception {
  final String message;
  final String? code;
  ApiException(this.message, {this.code});
  @override
  String toString() => message;
}

/// Signed in with Firebase, but no profile saved in our database yet.
class NoProfileException implements Exception {}

class Api {
  /// The profile (id, name, email, barangay, contact) of the signed-in person.
  static Map<String, dynamic>? currentUser;

  /// Firebase gives a fresh, signed login token; the backend checks it.
  static Future<String?> _idToken() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return null;
    try {
      return await u.getIdToken();
    } catch (_) {
      return null;
    }
  }

  static Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    var uri = Uri.parse('$apiBaseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }
    final token = await _idToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    http.Response res;
    try {
      switch (method) {
        case 'POST':
          res = await http.post(uri, headers: headers, body: jsonEncode(body ?? {}));
          break;
        case 'PUT':
          res = await http.put(uri, headers: headers, body: jsonEncode(body ?? {}));
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: headers);
          break;
        default:
          res = await http.get(uri, headers: headers);
      }
    } catch (_) {
      throw ApiException('Cannot reach the server. Is the backend running?');
    }

    dynamic data;
    if (res.body.isNotEmpty) {
      try {
        data = jsonDecode(res.body);
      } catch (_) {}
    }
    if (res.statusCode >= 400) {
      final msg = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Something went wrong (${res.statusCode})';
      final code = (data is Map && data['code'] != null) ? data['code'].toString() : null;
      throw ApiException(msg, code: code);
    }
    return data;
  }

  // ---------- Profile ----------
  /// Loads your profile. Throws [NoProfileException] if you have none yet.
  static Future<void> loadProfile() async {
    try {
      final data = await _send('GET', '/auth/me');
      currentUser = Map<String, dynamic>.from(data as Map);
    } on ApiException catch (e) {
      if (e.code == 'NO_PROFILE') throw NoProfileException();
      rethrow;
    }
  }

  static Future<void> createProfile({
    required String name,
    String? barangay,
    String? contact,
  }) async {
    final data = await _send('POST', '/auth/profile', body: {
      'name': name,
      'barangay': barangay ?? '',
      'contact': contact ?? '',
    });
    currentUser = Map<String, dynamic>.from(data as Map);
  }

  // ---------- Listings ----------
  static Future<List<Listing>> getListings({
    String? search,
    String? category,
    bool? free,
  }) async {
    final query = <String, String>{};
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (category != null) query['category'] = category;
    if (free != null) query['free'] = free.toString();
    final data = await _send('GET', '/listings', query: query);
    return (data as List)
        .map((e) => Listing.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<Listing> getListing(String id) async {
    final data = await _send('GET', '/listings/$id');
    return Listing.fromJson(Map<String, dynamic>.from(data as Map));
  }

  static Future<void> createListing(Map<String, dynamic> body) async {
    await _send('POST', '/listings', body: body);
  }

  static Future<void> deleteListing(String id) async {
    await _send('DELETE', '/listings/$id');
  }

  /// Buy (for sale) or claim (free) an item: reserves it for you.
  static Future<void> reserve(String id) async {
    await _send('POST', '/listings/$id/reserve');
  }

  /// Buyer confirms they received the item.
  static Future<void> markReceived(String id) async {
    await _send('POST', '/listings/$id/received');
  }

  /// Buyer cancels, or seller releases, a reservation.
  static Future<void> cancelReservation(String id) async {
    await _send('POST', '/listings/$id/cancel');
  }

  static Future<Activity> getActivity() async {
    final d = await _send('GET', '/listings/activity') as Map;
    List<Listing> parse(dynamic l) => (l as List)
        .map((e) => Listing.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return Activity(
      purchases: parse(d['purchases']),
      claimed: parse(d['claimed']),
      mine: parse(d['mine']),
    );
  }

  // ---------- Messages ----------
  static Future<List<Conversation>> getConversations() async {
    final d = await _send('GET', '/messages/conversations');
    return (d as List)
        .map((e) => Conversation.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Opens (or creates) your chat with the seller of a listing. Returns the chat id.
  static Future<String> startConversation(String listingId) async {
    final d = await _send('POST', '/messages/start', body: {'listingId': listingId});
    return (d as Map)['id'].toString();
  }

  static Future<ChatThread> getThread(String conversationId) async {
    final d = Map<String, dynamic>.from(
        await _send('GET', '/messages/conversations/$conversationId') as Map);
    final msgs = ((d['messages'] as List?) ?? [])
        .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return ChatThread(info: Conversation.fromJson(d), messages: msgs);
  }

  static Future<void> sendMessage(String conversationId, String text) async {
    await _send('POST', '/messages/conversations/$conversationId', body: {'text': text});
  }

  // ---------- Photos ----------
  /// Uploads one photo and returns its server path (e.g. /uploads/abc.jpg).
  static Future<String> uploadImage(Uint8List bytes, String filename) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBaseUrl/uploads'));
    final token = await _idToken();
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.files.add(http.MultipartFile.fromBytes(
      'image',
      bytes,
      filename: filename.isEmpty ? 'photo.jpg' : filename,
    ));

    http.Response res;
    try {
      res = await http.Response.fromStream(await req.send());
    } catch (_) {
      throw ApiException('Cannot reach the server. Is the backend running?');
    }
    dynamic data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {}
    if (res.statusCode >= 400) {
      throw ApiException((data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Upload failed (${res.statusCode})');
    }
    return (data as Map)['url'].toString();
  }

  // ---------- Notifications ----------
  static Future<int> getUnreadCount() async {
    final d = await _send('GET', '/messages/unread-count') as Map;
    return (d['count'] as num?)?.toInt() ?? 0;
  }

  static Future<void> registerDevice(String token, String platform) async {
    await _send('POST', '/devices', body: {'token': token, 'platform': platform});
  }

  static Future<void> unregisterDevice(String token) async {
    await _send('POST', '/devices/remove', body: {'token': token});
  }
}
