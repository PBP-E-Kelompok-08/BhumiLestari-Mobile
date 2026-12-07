import 'package:bhumilestari_mobile/chat/models/json_parse.dart';

/// Konfigurasi bot auto-reply dan jam operasional penjual.
class SellerBotSettings {
  const SellerBotSettings({
    this.isAutoReplyEnabled = true,
    this.botName = 'BhumiBot',
    this.welcomeMessage = '',
    this.operatingHoursStart = '08:00',
    this.operatingHoursEnd = '19:00',
    this.closedMessage = '',
    this.updatedAt,
  });

  factory SellerBotSettings.fromJson(Map<String, dynamic> json) {
    return SellerBotSettings(
      isAutoReplyEnabled: ChatJson.asBool(
        json['is_auto_reply_enabled'],
        fallback: true,
      ),
      botName: ChatJson.asString(json['bot_name'], fallback: 'BhumiBot'),
      welcomeMessage: ChatJson.asString(json['welcome_message']),
      operatingHoursStart: ChatJson.asString(
        json['operating_hours_start'],
        fallback: '08:00',
      ),
      operatingHoursEnd: ChatJson.asString(
        json['operating_hours_end'],
        fallback: '19:00',
      ),
      closedMessage: ChatJson.asString(json['closed_message']),
      updatedAt: ChatJson.asDateTime(json['updated_at']),
    );
  }

  final bool isAutoReplyEnabled;
  final String botName;
  final String welcomeMessage;
  final String operatingHoursStart;
  final String operatingHoursEnd;
  final String closedMessage;
  final DateTime? updatedAt;

  SellerBotSettings copyWith({
    bool? isAutoReplyEnabled,
    String? botName,
    String? welcomeMessage,
    String? operatingHoursStart,
    String? operatingHoursEnd,
    String? closedMessage,
  }) {
    return SellerBotSettings(
      isAutoReplyEnabled: isAutoReplyEnabled ?? this.isAutoReplyEnabled,
      botName: botName ?? this.botName,
      welcomeMessage: welcomeMessage ?? this.welcomeMessage,
      operatingHoursStart: operatingHoursStart ?? this.operatingHoursStart,
      operatingHoursEnd: operatingHoursEnd ?? this.operatingHoursEnd,
      closedMessage: closedMessage ?? this.closedMessage,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'is_auto_reply_enabled': isAutoReplyEnabled,
    'bot_name': botName,
    'welcome_message': welcomeMessage,
    'operating_hours_start': operatingHoursStart,
    'operating_hours_end': operatingHoursEnd,
    'closed_message': closedMessage,
  };

  /// Menampilkan format `HH.MM` sesuai mockup Figma tanpa mengubah payload `HH:MM`.
  static String formatDisplayTime(String hhmm) => hhmm.replaceAll(':', '.');
}
