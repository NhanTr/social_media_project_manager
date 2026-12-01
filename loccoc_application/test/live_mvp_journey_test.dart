import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as image;
import 'package:loccoc_application/core/config/app_config.dart';
import 'package:loccoc_application/core/network/api_client.dart';
import 'package:loccoc_application/core/network/posts_api.dart';
import 'package:loccoc_application/core/storage/post_local_store.dart';
import 'package:loccoc_application/features/auth/auth_controller.dart';
import 'package:loccoc_application/features/composer/composer_adapters.dart';
import 'package:loccoc_application/features/composer/composer_controller.dart';
import 'package:loccoc_application/features/feed/feed_cache.dart';
import 'package:loccoc_application/features/feed/feed_controller.dart';
import 'package:loccoc_application/features/friends/friends_controller.dart';

import 'support/isolated_session_storage.dart';
import 'support/live_post_fixtures.dart';

Future<AuthController> signIn(http.Client client, String phone) async {
  final storage = IsolatedSessionStorage();
  final auth = AuthController(
    api: ApiClient(client: client, storage: storage),
    storage: storage,
  );
  addTearDown(auth.dispose);
  expect(await auth.requestPhoneOtp(phone), isTrue, reason: auth.errorMessage);
  expect(auth.lastOtpMock, isNotNull);
  expect(await auth.verifyPhoneOtp(phone, auth.lastOtpMock!), isTrue);
  expect(auth.status, AuthStatus.requiresTerms);
  final terms = await auth.getLatestTerms();
  expect(terms, isNotNull);
  expect(await auth.acceptTerms(terms!.id), isTrue, reason: auth.errorMessage);
  expect(auth.status, AuthStatus.authenticated);
  return auth;
}

void main() {
  const gateway = String.fromEnvironment('LOCCOC_ACCEPTANCE_GATEWAY');
  test(
    'live Flutter auth, friend request, media publication, feed and block',
    () async {
      final uri = Uri.parse(gateway);
      expect(uri.scheme, 'http');
      expect(uri.host, 'localhost');
      expect(uri.hasPort, isTrue);
      final originalBaseUrl = AppConfig.baseUrl;
      AppConfig.baseUrl = gateway;
      addTearDown(() => AppConfig.baseUrl = originalBaseUrl);
      final client = http.Client();
      addTearDown(client.close);

      final author = await signIn(client, '+84901111004');
      final reader = await signIn(client, '+84901111005');
      final authorId = author.currentUser!.id;
      final readerId = reader.currentUser!.id;
      final readerPosts = PostsApi(reader.apiClient);
      final authorFriends = FriendsController(api: author.apiClient);
      final readerFriends = FriendsController(api: reader.apiClient);
      addTearDown(authorFriends.dispose);
      addTearDown(readerFriends.dispose);

      final temp = await Directory.systemTemp.createTemp('loccoc-live-');
      addTearDown(() => temp.delete(recursive: true));
      final photo = image.encodeJpg(image.Image(width: 32, height: 32));
      final composerApi = LoseFirstPublishResponseApi(author.apiClient);
      final composer = ComposerController(
        api: composerApi,
        accountId: authorId,
        picker: SyntheticLargePhotoPicker(photo),
        store: LocalComposerDraftStore(
          authorId,
          store: PostLocalStore(accountId: authorId, directory: temp.path),
        ),
      );
      addTearDown(composer.dispose);
      await composer.initialize();
      await composer.pick(camera: false);
      expect(await composer.setCaption('Ảnh kiểm thử LocCoc'), isTrue);
      expect(await composer.publish(), isNull);
      expect(composer.uncertain, isTrue);
      expect(composerApi.committed, isNotNull);
      final post = await composer.publish();
      expect(post, isNotNull, reason: composer.error);
      final postId = post!.id;
      expect(postId, composerApi.committed!.id);
      expect(
        (await reader.apiClient.get('/api/v1/posts/$postId')).statusCode,
        403,
      );

      expect(await authorFriends.sendFriendRequest(readerId), isTrue);
      await readerFriends.loadIncomingRequests();
      final request = readerFriends.incomingRequests.singleWhere(
        (item) => item.senderId == authorId,
      );
      expect(await readerFriends.acceptFriendRequest(request.id), isTrue);
      expect(readerFriends.friends.map((item) => item.id), contains(authorId));
      final feed = FeedController(
        api: readerPosts,
        accountId: readerId,
        cache: FeedCache(
          store: PostLocalStore(accountId: readerId, directory: temp.path),
        ),
      );
      addTearDown(feed.dispose);
      await feed.refresh();
      expect(feed.error, isNull);
      expect(feed.items.map((item) => item.id), [postId]);
      final preview = feed.previewFor(postId);
      expect(
        preview,
        isNotNull,
        reason: 'Reader downloads the published image',
      );
      expect(image.decodeImage(preview!), isNotNull);
      expect((await readerPosts.detail(postId)).caption, 'Ảnh kiểm thử LocCoc');

      final published = [postId];
      for (var index = 0; index < 25; index++) {
        final response = await author.apiClient.post(
          '/api/v1/posts',
          body: {
            'mediaType': 'IMAGE',
            'mediaUrl': 'https://example.test/fixture.jpg',
            'caption': 'Pagination fixture $index',
            'visibility': 'FRIENDS_ONLY',
          },
        );
        expect(response.statusCode, 201);
        published.add((response.data as Map<String, dynamic>)['id'] as int);
      }
      final firstPage = await readerPosts.feed(limit: 25);
      expect(firstPage.hasNext, isTrue);
      expect(firstPage.items, hasLength(25));
      final lastPage = await readerPosts.feed(
        cursor: firstPage.nextCursor!,
        limit: 25,
      );
      expect(lastPage.hasNext, isFalse);
      expect(
        [...firstPage.items, ...lastPage.items].map((item) => item.id),
        orderedEquals(published.reversed),
      );

      expect(await readerFriends.blockUser(authorId), isTrue);
      expect(
        readerFriends.friends.map((item) => item.id),
        isNot(contains(authorId)),
      );
      await feed.refresh();
      expect(feed.error, isNull);
      expect(feed.items, isEmpty);
      expect(
        (await reader.apiClient.get('/api/v1/posts/$postId')).statusCode,
        403,
      );
      expect(await readerFriends.unblockUser(authorId), isTrue);
      expect(await authorFriends.sendFriendRequest(readerId), isTrue);
      await author.logout();
      expect(author.status, AuthStatus.unauthenticated);
    },
    skip: gateway.isEmpty
        ? 'Run scripts/check_backend_closeout.py --with-flutter'
        : false,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
