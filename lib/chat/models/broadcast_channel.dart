import 'package:bhumilestari_mobile/chat/models/chat_session.dart';
import 'package:bhumilestari_mobile/chat/models/json_parse.dart';

/// Saluran siaran resmi milik toko.
class BroadcastChannel {
  const BroadcastChannel({
    required this.id,
    required this.name,
    this.description = '',
    this.sellerEmail = '',
    this.storeName = '',
    this.logoUrl = '',
    this.followersCount = 0,
    this.isArchived = false,
    this.isOwner = false,
    this.isFollowing = false,
    this.isAdded = false,
    this.lastMessage,
  });

  factory BroadcastChannel.fromJson(Map<String, dynamic> json) {
    return BroadcastChannel(
      id: ChatJson.asInt(json['id']),
      name: ChatJson.asString(json['name']),
      description: ChatJson.asString(json['description']),
      sellerEmail: ChatJson.asString(json['seller_email']),
      storeName: ChatJson.asString(json['store_name']),
      logoUrl: ChatJson.asString(json['logo_url']),
      followersCount: ChatJson.asInt(json['followers_count']),
      isArchived: ChatJson.asBool(json['is_archived']),
      isOwner: ChatJson.asBool(json['is_owner']),
      isFollowing: ChatJson.asBool(json['is_following']),
      isAdded: ChatJson.asBool(json['is_added']),
      lastMessage: ChatLastMessage.tryFromJson(json['last_message']),
    );
  }

  final int id;
  final String name;
  final String description;
  final String sellerEmail;
  final String storeName;
  final String logoUrl;
  final int followersCount;
  final bool isArchived;
  final bool isOwner;
  final bool isFollowing;
  final bool isAdded;
  final ChatLastMessage? lastMessage;

  BroadcastChannel copyWith({
    int? followersCount,
    bool? isArchived,
    bool? isFollowing,
    bool? isAdded,
  }) {
    return BroadcastChannel(
      id: id,
      name: name,
      description: description,
      sellerEmail: sellerEmail,
      storeName: storeName,
      logoUrl: logoUrl,
      followersCount: followersCount ?? this.followersCount,
      isArchived: isArchived ?? this.isArchived,
      isOwner: isOwner,
      isFollowing: isFollowing ?? this.isFollowing,
      isAdded: isAdded ?? this.isAdded,
      lastMessage: lastMessage,
    );
  }
}

/// Pesan siaran individual pada BroadcastChannel.
class BroadcastMessage {
  const BroadcastMessage({
    required this.id,
    required this.content,
    this.viewedCount = 0,
    this.createdAt,
  });

  factory BroadcastMessage.fromJson(Map<String, dynamic> json) {
    return BroadcastMessage(
      id: ChatJson.asInt(json['id']),
      content: ChatJson.asString(json['content']),
      viewedCount: ChatJson.asInt(json['viewed_count']),
      createdAt: ChatJson.asDateTime(json['created_at']),
    );
  }

  final int id;
  final String content;
  final int viewedCount;
  final DateTime? createdAt;
}

/// Respons daftar channel dari `GET /api/v1/chat/broadcast/channels/`.
class BroadcastChannelListResult {
  const BroadcastChannelListResult({
    required this.tab,
    required this.total,
    this.myChannel,
    this.otherChannels = const [],
    this.channels = const [],
  });

  factory BroadcastChannelListResult.fromJson(Map<String, dynamic> json) {
    final myChannelRaw = json['my_channel'];
    return BroadcastChannelListResult(
      tab: ChatJson.asString(json['tab'], fallback: 'semua'),
      total: ChatJson.asInt(json['total']),
      myChannel: myChannelRaw is Map
          ? BroadcastChannel.fromJson(ChatJson.asMap(myChannelRaw))
          : null,
      otherChannels: ChatJson.asMapList(json['other_channels'])
          .map(BroadcastChannel.fromJson)
          .toList(growable: false),
      channels: ChatJson.asMapList(json['channels'])
          .map(BroadcastChannel.fromJson)
          .toList(growable: false),
    );
  }

  final String tab;
  final int total;
  final BroadcastChannel? myChannel;
  final List<BroadcastChannel> otherChannels;
  final List<BroadcastChannel> channels;
}

/// Respons isi pesan channel yang telah diurutkan kronologis (lama -> baru).
class BroadcastMessagesResult {
  const BroadcastMessagesResult({
    required this.channel,
    required this.messages,
  });

  factory BroadcastMessagesResult.fromJson(Map<String, dynamic> json) {
    final parsed = ChatJson.asMapList(json['messages'])
        .map(BroadcastMessage.fromJson)
        .toList();
    // Backend memakai ordering `-created_at`; urutkan kronologis untuk tampilan chat.
    parsed.sort((a, b) {
      final timeA = a.createdAt;
      final timeB = b.createdAt;
      if (timeA != null && timeB != null) {
        return timeA.compareTo(timeB);
      }
      return a.id.compareTo(b.id);
    });

    return BroadcastMessagesResult(
      channel: BroadcastChannel.fromJson(ChatJson.asMap(json['channel'])),
      messages: List<BroadcastMessage>.unmodifiable(parsed),
    );
  }

  final BroadcastChannel channel;
  final List<BroadcastMessage> messages;
}

/// Respons toggle follow/unfollow channel.
class BroadcastFollowResult {
  const BroadcastFollowResult({
    required this.channelId,
    required this.isFollowing,
    required this.followersCount,
    required this.message,
  });

  factory BroadcastFollowResult.fromJson(Map<String, dynamic> json) {
    return BroadcastFollowResult(
      channelId: ChatJson.asInt(json['channel_id']),
      isFollowing: ChatJson.asBool(json['is_following']),
      followersCount: ChatJson.asInt(json['followers_count']),
      message: ChatJson.asString(json['message']),
    );
  }

  final int channelId;
  final bool isFollowing;
  final int followersCount;
  final String message;
}
