import '../models/broadcast_channel.dart';
import '../../user/user_session.dart';

/// Older deployments have no channel logo field. Only an owned channel may
/// fall back to the signed-in seller's own profile picture.
String? channelLogo(BroadcastChannel? channel) {
  if (channel == null) return null;
  final user = UserSession.user;
  if (channel.isOwner && user?['role'] == 'seller') {
    final own = (user?['logo_url'] as String?)?.trim();
    if (own != null && own.isNotEmpty) return own;
  }
  return channel.logoUrl.trim().isEmpty ? null : channel.logoUrl;
}
