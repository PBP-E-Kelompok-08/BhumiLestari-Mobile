import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_channel_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_channel_list_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/widgets/channel_logo.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_list_tile.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_room_widgets.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/user/widgets/user_avatar.dart';

class _TokenStore implements AuthTokenStore {
  @override
  Future<String?> read() async => 'test-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    UserSession.user = null;
  });
  tearDown(() => UserSession.user = null);

  test('logo API tetap tersedia setelah follow atau arsip berubah', () {
    final channel = BroadcastChannel.fromJson({
      'id': 9,
      'name': 'Toko',
      'logo_url': '/media/logo.png',
    }).copyWith(isArchived: true, isFollowing: true);
    expect(channel.logoUrl, '/media/logo.png');
    expect(channel.isArchived, isTrue);
    expect(channel.isFollowing, isTrue);
  });

  test('API lama dan logo kosong tetap kompatibel', () {
    for (final json in <Map<String, dynamic>>[
      {},
      {'logo_url': null},
      {'logo_url': ''},
    ]) {
      expect(channelLogo(BroadcastChannel.fromJson(json)), isNull);
    }
  });

  test('channel sendiri memakai foto profil terbaru dari sesi seller', () {
    UserSession.user = {'role': 'seller', 'logo_url': '/media/new.png'};
    expect(
      channelLogo(
        const BroadcastChannel(
          id: 9,
          name: 'Toko',
          isOwner: true,
          logoUrl: '/media/old.png',
        ),
      ),
      '/media/new.png',
    );
  });

  test('foto pengguna tidak dipakai untuk channel toko lain', () {
    UserSession.user = {'role': 'seller', 'logo_url': '/media/mine.png'};
    expect(
      channelLogo(
        const BroadcastChannel(
          id: 10,
          name: 'Toko lain',
          logoUrl: '/media/other.png',
        ),
      ),
      '/media/other.png',
    );
    expect(
      channelLogo(const BroadcastChannel(id: 11, name: 'Tanpa foto')),
      isNull,
    );
  });

  for (final seller in [true, false]) {
    for (final legacyApi in [true, false]) {
      testWidgets(
        'logo daftar dan ruang channel: seller=$seller API lama=$legacyApi',
        (tester) async {
          const mine = 'https://images.example.test/mine.png';
          const store = 'https://images.example.test/store.png';
          UserSession.user = {
            'role': seller ? 'seller' : 'buyer',
            'logo_url': mine,
          };
          final channel = {
            'id': 9,
            'name': 'Channel Berrilium',
            'is_owner': seller,
            'is_added': true,
            'followers_count': 0,
            if (!legacyApi) 'logo_url': store,
          };
          final service = ChatService(
            client: ApiClient(
              baseUrl: 'https://api.example.test',
              tokenStore: _TokenStore(),
              client: MockClient(
                (request) async => http.Response(
                  jsonEncode(
                    request.url.path.endsWith('/messages/')
                        ? {
                            'status': 'success',
                            'channel': channel,
                            'messages': [],
                          }
                        : {
                            'status': 'success',
                            'tab': 'semua',
                            'total': 1,
                            'my_channel': seller ? channel : null,
                            'other_channels': seller ? [] : [channel],
                            'channels': [channel],
                          },
                  ),
                  200,
                ),
              ),
            ),
          );
          final expected = seller
              ? mine
              : legacyApi
              ? null
              : store;
          await tester.pumpWidget(
            MaterialApp(
              home: seller
                  ? SellerChannelListPage(
                      storeName: 'Berrilium',
                      chatService: service,
                      pollingInterval: null,
                    )
                  : BuyerChannelListPage(
                      buyerName: 'Pembeli',
                      chatService: service,
                      pollingInterval: null,
                    ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<ChatConversationListTile>(
                  find.byType(ChatConversationListTile),
                )
                .avatarUrl,
            expected,
          );
          await tester.tap(find.text('Channel Berrilium'));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<ChatRoomAppBar>(find.byType(ChatRoomAppBar))
                .avatarUrl,
            expected,
          );
          if (expected != null) {
            expect(
              tester.widget<UserAvatar>(find.byType(UserAvatar)).url,
              expected,
            );
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
