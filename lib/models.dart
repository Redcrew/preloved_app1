import 'config.dart';

/// Photos are stored as '/uploads/xxx.jpg'; the app needs the full address.
String _absoluteUrl(String u) =>
    (u.startsWith('http://') || u.startsWith('https://')) ? u : '$apiBaseUrl$u';

String formatPeso(num v) {
  final s = v.round().toString();
  final withCommas =
      s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return '₱$withCommas';
}

/// Length, width, height in cm: from the saved sizes, or read from text like "120 x 60 x 75 cm".
List<double>? _parseDims(Map<String, dynamic> j) {
  final d = j['dimensions'];
  if (d is Map && d['length'] is num && d['width'] is num && d['height'] is num) {
    return [
      (d['length'] as num).toDouble(),
      (d['width'] as num).toDouble(),
      (d['height'] as num).toDouble(),
    ];
  }
  final m = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*[x×*]\s*(\d+(?:[.,]\d+)?)\s*[x×*]\s*(\d+(?:[.,]\d+)?)',
    caseSensitive: false,
  ).firstMatch((j['size'] ?? '').toString());
  if (m == null) return null;
  double n(String t) => double.tryParse(t.replaceAll(',', '.')) ?? 0;
  final v = [n(m.group(1)!), n(m.group(2)!), n(m.group(3)!)];
  return v.every((x) => x >= 1 && x <= 1000) ? v : null;
}

class Listing {
  final String id;
  final String title;
  final String description;
  final String category;
  final String condition;
  final String location;
  final String size;
  final String status;
  final bool isFree;
  final num price;
  final List<String> images;
  final String sellerId;
  final String sellerName;
  final String sellerContact;
  final String buyerId;
  final String buyerName;
  final String buyerContact;
  final double? lengthCm;
  final double? widthCm;
  final double? heightCm;

  Listing({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.condition,
    required this.location,
    required this.size,
    required this.status,
    required this.isFree,
    required this.price,
    required this.images,
    required this.sellerId,
    required this.sellerName,
    required this.sellerContact,
    required this.buyerId,
    required this.buyerName,
    required this.buyerContact,
    this.lengthCm,
    this.widthCm,
    this.heightCm,
  });

  factory Listing.fromJson(Map<String, dynamic> j) {
    final seller = j['seller'];
    final Map? sellerMap = seller is Map ? seller : null;
    final buyer = j['buyer'];
    final Map? buyerMap = buyer is Map ? buyer : null;
    final dims = _parseDims(j);
    return Listing(
      id: (j['_id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      category: (j['category'] ?? 'Others').toString(),
      condition: (j['condition'] ?? '').toString(),
      location: (j['location'] ?? '').toString(),
      size: (j['size'] ?? '').toString(),
      status: (j['status'] ?? 'available').toString(),
      isFree: j['isFree'] == true,
      price: j['price'] is num ? j['price'] as num : 0,
      images: ((j['images'] as List?) ?? []).map((e) => _absoluteUrl(e.toString())).toList(),
      sellerId: sellerMap != null
          ? (sellerMap['_id'] ?? '').toString()
          : (seller ?? '').toString(),
      sellerName: sellerMap != null ? (sellerMap['name'] ?? 'Unknown').toString() : '',
      sellerContact: sellerMap != null ? (sellerMap['contact'] ?? '').toString() : '',
      buyerId: buyerMap != null
          ? (buyerMap['_id'] ?? '').toString()
          : (buyer ?? '').toString(),
      buyerName: buyerMap != null ? (buyerMap['name'] ?? '').toString() : '',
      buyerContact: buyerMap != null ? (buyerMap['contact'] ?? '').toString() : '',
      lengthCm: dims?[0],
      widthCm: dims?[1],
      heightCm: dims?[2],
    );
  }

  bool get hasDimensions => lengthCm != null && widthCm != null && heightCm != null;

  String get priceLabel => isFree ? 'Free to claim' : formatPeso(price);

  String get statusLabel {
    switch (status) {
      case 'reserved':
        return 'Reserved';
      case 'sold':
        return 'Sold';
      case 'donated':
        return 'Donated';
      default:
        return 'Available';
    }
  }

  String get conditionLabel => condition.isEmpty
      ? ''
      : condition[0].toUpperCase() + condition.substring(1);
}

class Activity {
  final List<Listing> purchases;
  final List<Listing> claimed;
  final List<Listing> mine;
  Activity({required this.purchases, required this.claimed, required this.mine});
}

String formatChatTime(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  if (t.year == now.year && t.month == now.month && t.day == now.day) {
    return '$hh:$mm';
  }
  return '${t.day}/${t.month} $hh:$mm';
}

class Conversation {
  final String id;
  final String listingId;
  final String listingTitle;
  final String listingCategory;
  final String otherName;
  final String lastMessage;
  final DateTime? lastAt;
  final bool unread;

  Conversation({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingCategory,
    required this.otherName,
    required this.lastMessage,
    required this.lastAt,
    this.unread = false,
  });

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: (j['id'] ?? '').toString(),
        listingId: (j['listingId'] ?? '').toString(),
        listingTitle: (j['listingTitle'] ?? '').toString(),
        listingCategory: (j['listingCategory'] ?? 'Others').toString(),
        otherName: (j['otherName'] ?? '').toString(),
        lastMessage: (j['lastMessage'] ?? '').toString(),
        lastAt: DateTime.tryParse((j['lastAt'] ?? '').toString())?.toLocal(),
        unread: j['unread'] == true,
      );
}

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: (j['id'] ?? '').toString(),
        senderId: (j['senderId'] ?? '').toString(),
        text: (j['text'] ?? '').toString(),
        createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString())?.toLocal(),
      );
}

class ChatThread {
  final Conversation info;
  final List<ChatMessage> messages;
  ChatThread({required this.info, required this.messages});
}
