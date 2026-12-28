import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:picto_frontend/models/chatting_msg.dart';
import 'package:picto_frontend/models/photo.dart';
import 'package:picto_frontend/screens/upload/upload_request.dart';
import 'package:picto_frontend/services/api_client.dart';
import 'package:picto_frontend/services/auth_session.dart';
import 'package:picto_frontend/services/chatting_scheduler_service/chatting_api.dart';
import 'package:picto_frontend/services/chatting_scheduler_service/chatting_socket.dart';
import 'package:picto_frontend/services/folder_manager_service/folder_api.dart';
import 'package:picto_frontend/services/photo_manager_service/photo_manager_api.dart';
import 'package:picto_frontend/services/photo_store_service/photo_store_api.dart';
import 'package:picto_frontend/services/pre_processor_service/processor_api.dart';
import 'package:picto_frontend/services/session_scheduler_service/session_socket.dart';
import 'package:picto_frontend/services/user_manager_service/user_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 앱의 통신 코드를 켜 놓은 서버와 맞춰 본다. 시험용 회원은 끝나면 탈퇴한다.
///
///     flutter test test/server_test.dart \
///       --dart-define=PICTO_URL=http://localhost:8000 --dart-define=MAIL_URL=http://localhost:8025
const serverUrl = String.fromEnvironment("PICTO_URL");
const mailUrl = String.fromEnvironment("MAIL_URL", defaultValue: "http://localhost:8025");

const password = "picto-test-1234";
const seoul = LatLng(37.5665, 126.9780);
const busan = LatLng(35.1796, 129.0756);

/// 회원의 로그인 정보. 앱에는 한 명만 로그인할 수 있으므로 [use]로 바꿔 가며 쓴다.
class Member {
  Member(this.email) {
    keep();
  }

  final String email;
  late String accessToken, refreshToken;
  late int id;

  void keep() {
    accessToken = AuthSession().accessToken!;
    refreshToken = AuthSession().refreshToken!;
    id = AuthSession().ownerId!;
  }

  Future<void> use() =>
      AuthSession().save(accessToken: accessToken, refreshToken: refreshToken, ownerId: id);
}

Future<String> readCode(String email) async {
  final mail = Dio(BaseOptions(baseUrl: mailUrl));
  for (var i = 0; i < 20; i++) {
    final found = await mail.get("/api/v1/search", queryParameters: {"query": "to:$email"});
    if ((found.data["messages"] as List).isNotEmpty) {
      final message = await mail.get("/api/v1/message/${found.data["messages"][0]["ID"]}");
      return RegExp(r"\n\n([A-Z0-9]{6})").firstMatch(message.data["Text"])![1]!;
    }
    await Future.delayed(const Duration(milliseconds: 500));
  }
  fail("$email에게 온 메일이 없습니다.");
}

Future<Member> join(String name, LatLng position) async {
  final unique = "$name${Random().nextInt(1 << 32)}";
  final email = "$unique@example.com";
  final api = UserManagerApi();
  await api.checkEmail(email);
  await api.sendEmailCode(email);
  final code = await readCode(email);
  expect(await api.verifyEmailCode(email: email, code: "??????"), isNotNull);
  expect(await api.verifyEmailCode(email: email, code: code), isNull);
  await api.signup(
    email: email,
    password: password,
    name: name,
    accountName: unique,
    lat: position.latitude,
    lng: position.longitude,
  );
  await api.signin(email, password);
  return Member(email);
}

UploadRequest request({bool frame = false, bool shared = true}) => UploadRequest(
      userId: AuthSession().ownerId!,
      lat: seoul.latitude,
      lng: seoul.longitude,
      frameActive: frame,
      sharedActive: shared,
    );

Matcher failsWith(int status) =>
    throwsA(isA<DioException>().having((e) => e.response?.statusCode, "status", status));

Future<void> waitUntil(bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await Future.delayed(const Duration(milliseconds: 100));
  }
  expect(done(), isTrue, reason: "10초 안에 끝나지 않았다.");
}

void main() {
  if (serverUrl.isEmpty) {
    test('서버 시험', () {}, skip: "PICTO_URL을 주면 실행한다.");
    return;
  }

  late Member owner, friend;
  late Photo photo;

  setUpAll(() async {
    dotenv.testLoad(fileInput: "SERVER_URL=$serverUrl");
    SharedPreferences.setMockInitialValues({});
    owner = await join("owner", seoul);
    friend = await join("friend", busan);
    await owner.use();
    photo = await PreProcessorApi().uploadPhoto(request(), filePath: "assets/images/banner1.jpg");
  });

  tearDownAll(() async {
    for (final member in [owner, friend]) {
      await member.use();
      await UserManagerApi().withdraw(password: password);
    }
    expect(AuthSession().isLoggedIn, isFalse);
  });

  test('가입한 이메일로는 다시 가입할 수 없고, 비밀번호가 틀리면 로그인할 수 없다', () async {
    await owner.use();
    await expectLater(UserManagerApi().checkEmail(owner.email), failsWith(409));
    await expectLater(UserManagerApi().signin(owner.email, "wrong-password"), failsWith(401));
    // 로그인에 실패해도 지금 로그인은 그대로다.
    expect(AuthSession().accessToken, owner.accessToken);
  });

  test('내 정보, 필터, 태그를 바꾼다', () async {
    await owner.use();
    final api = UserManagerApi();
    await api.modifyFilter(sort: "조회수순", period: "전체");
    await api.modifyTags(["산", "강"]);
    final accountName = "o${owner.id}";
    await api.modifyUserInfo(
        name: "새이름", accountName: accountName, intro: "안녕하세요", profileActive: true);

    final info = await api.getMyInfo();
    expect(info["user"]["name"], "새이름");
    expect(info["user"]["accountName"], accountName);
    expect(info["user"]["intro"], "안녕하세요");
    expect(info["user"]["email"], owner.email);
    expect(info["filter"]["sort"], "조회수순");
    expect(info["filter"]["period"], "전체");
    expect(info["tags"], unorderedEquals(["산", "강"]));

    await friend.use();
    await expectLater(
      api.modifyUserInfo(name: "친구", accountName: accountName, intro: "", profileActive: true),
      failsWith(409),
    );
    final other = await api.getUserByUserId(userId: owner.id);
    expect(other.accountName, accountName);
    expect(other.email, isNull);
    expect((await api.getUserByEmail(email: owner.email)).userId, owner.id);
  });

  test('올린 사진을 내려받고 대표 사진으로 정한다', () async {
    await owner.use();
    expect(photo.userId, owner.id);
    expect(photo.lat, closeTo(seoul.latitude, 1e-6));
    expect(photo.tag, isNotEmpty);

    final original =
        await PhotoStoreApi().downloadPhoto(photoId: photo.photoId, size: PhotoSize.original);
    final small =
        await PhotoStoreApi().downloadPhoto(photoId: photo.photoId, size: PhotoSize.thumbnail);
    expect(small!.length, lessThan(original!.length));

    final api = UserManagerApi();
    expect((await api.getUserByUserId(userId: owner.id)).profilePhotoId, isNull);
    await api.updateProfilePhoto(photoId: photo.photoId);
    expect((await api.getMyInfo())["user"]["profilePhotoId"], photo.photoId);
    await friend.use();
    expect((await api.getUserByUserId(userId: owner.id)).profilePhotoId, photo.photoId);
  });

  test('위치는 5개까지 저장하고 지울 수 있다', () async {
    await owner.use();
    final api = PhotoStoreApi();
    for (var i = 0; i < 5; i++) {
      await api.saveFrame(request(frame: true, shared: false));
    }
    try {
      await api.saveFrame(request(frame: true, shared: false));
      fail("6번째 위치는 저장되지 않아야 한다.");
    } on DioException catch (e) {
      expect(errorMessage(e, ""), "위치 저장은 5개까지 가능합니다.");
    }
    final frames = await api.getFrames();
    expect(frames.length, 5);
    for (final frame in frames) {
      await api.deletePhoto(frame.photoId);
    }
    expect(await api.getFrames(), isEmpty);
    expect(await api.getLocation(lat: seoul.latitude, lng: seoul.longitude), isNotEmpty);
  });

  test('지도에서 사진을 찾고 좋아요와 조회수를 남긴다', () async {
    await friend.use();
    final api = PhotoManagerApi();
    await UserManagerApi().modifyTags([photo.tag]);
    await UserManagerApi().modifyFilter(sort: "좋아요순", period: "전체");
    expect(await api.getAroundPhotos(), isEmpty, reason: "가입한 곳(부산)은 사진에서 멀다.");

    await api.clickLike(photoId: photo.photoId);
    expect(await api.checkPhotoLike(photoId: photo.photoId), isTrue);
    await api.addView(photoId: photo.photoId);
    final liked = (await api.getLikePhotos()).single;
    expect((liked.photoId, liked.likes, liked.views), (photo.photoId, 1, 1));
    expect(
      await api.getRepresentative(locationType: "large", count: 3),
      contains(photo),
    );

    await api.clickLike(photoId: photo.photoId);
    expect(await api.checkPhotoLike(photoId: photo.photoId), isFalse);
  });

  test('위치를 보내면 근처에서 새로 공유한 사진을 받는다', () async {
    await friend.use();
    final received = <Photo>[];
    final socket = SessionSocket(currentLocation: () => seoul, onSharedPhoto: received.add);
    socket.connectWebSocket();
    var around = <Photo>[];
    for (var i = 0; i < 20 && around.isEmpty; i++) {
      await Future.delayed(const Duration(milliseconds: 500));
      around = await PhotoManagerApi().getAroundPhotos();
    }
    expect(around, contains(photo));

    await owner.use();
    final shared =
        await PreProcessorApi().uploadPhoto(request(), filePath: "assets/images/banner1.jpg");
    await waitUntil(() => received.contains(shared));
    await PhotoStoreApi().deletePhoto(shared.photoId);
    expect(await PhotoManagerApi().getPhoto(photoId: shared.photoId), isNull);
    socket.disconnectWebSocket();
  });

  test('폴더에 초대하고, 사진을 나누고, 대화한다', () async {
    await owner.use();
    final api = FolderManagerApi();
    expect((await api.getFolders()).single.isDefault, isTrue);
    final folder = await api.createFolder(folderName: "여행", content: "제주도");
    await api.copyPhotoToOtherFolder(photoId: photo.photoId, folderId: folder.folderId);
    await api.sendFolderInvitation(folderId: folder.folderId, receiverId: friend.id);

    await friend.use();
    await expectLater(api.getPhotosInFolder(folderId: folder.folderId), failsWith(404));
    final notice = (await api.getFolderInvitations()).single;
    await api.eventFolderInvitation(isAccept: true, noticeId: notice.noticeId);
    expect(await api.getPhotosInFolder(folderId: folder.folderId), [photo]);
    final users = await api.getUsersInFolder(folderId: folder.folderId);
    expect(users.map((user) => user.userId), unorderedEquals([owner.id, friend.id]));

    final received = <String, List<ChatMsg>>{"owner": [], "friend": []};
    final deleted = <int>[];
    Future<ChattingSocket> connect(Member member, String name) async {
      await member.use();
      final socket = ChattingSocket(
        folderId: folder.folderId,
        onConnect: () {},
        onMessage: received[name]!.add,
        onDelete: deleted.add,
        onError: fail,
      );
      expect(socket.sendChatMsg("연결 전"), isFalse);
      socket.connectWebSocket();
      await waitUntil(() => socket.connected);
      return socket;
    }

    final ownerSocket = await connect(owner, "owner");
    final friendSocket = await connect(friend, "friend");
    // 구독이 서버에 닿을 시간을 준다.
    await Future.delayed(const Duration(seconds: 1));
    expect(ownerSocket.sendChatMsg("안녕 👋"), isTrue);
    await waitUntil(() => received["owner"]!.isNotEmpty && received["friend"]!.isNotEmpty);
    expect(received["friend"]!.single.content, "안녕 👋");
    expect(received["friend"]!.single.userId, owner.id);
    final messages = await ChattingApi().getMessages(folderId: folder.folderId);
    expect(messages, received["friend"]);
    expect(
      await ChattingApi().getMessages(
        folderId: folder.folderId,
        before: messages.first.chattingId,
      ),
      isEmpty,
    );
    friendSocket.disconnectWebSocket();
    ownerSocket.disconnectWebSocket();

    // 만든 사람이 아니면 폴더에서 나가기만 한다.
    await api.removeFolder(folderId: folder.folderId);
    expect((await api.getFolders()).length, 1);
    await owner.use();
    expect((await api.getFolders()).length, 2);
    await api.removeFolder(folderId: folder.folderId);
    expect((await api.getFolders()).length, 1);
  });

  test('토큰이 만료되면 새로 받고, 비밀번호를 바꾸면 이전 토큰은 쓸 수 없다', () async {
    await owner.use();
    AuthSession().accessToken = "${owner.accessToken}x";
    await Future.wait([for (var i = 0; i < 5; i++) UserManagerApi().getMyInfo()]);
    expect(AuthSession().accessToken, isNot("${owner.accessToken}x"));
    owner.keep();
    final oldRefreshToken = owner.refreshToken;

    final api = UserManagerApi();
    await expectLater(
      api.changePassword(oldPassword: "wrong-password", newPassword: "new-$password"),
      failsWith(400),
    );
    await api.changePassword(oldPassword: password, newPassword: "new-$password");
    await api.getMyInfo();
    await api.changePassword(oldPassword: "new-$password", newPassword: password);
    owner.keep();

    var expired = 0;
    AuthInterceptor.onSessionExpired = () => expired++;
    await AuthSession().save(accessToken: "expired", refreshToken: oldRefreshToken);
    await expectLater(api.getMyInfo(), failsWith(401));
    expect(expired, 1);
    expect(AuthSession().isLoggedIn, isFalse);
  });

  test('올릴 수 없는 파일이면 이유를 알려 준다', () async {
    await owner.use();
    final file = File("${Directory.systemTemp.createTempSync().path}/broken.jpg")
      ..writeAsStringSync(jsonEncode("사진이 아님"));
    try {
      await PreProcessorApi().uploadPhoto(request(), filePath: file.path);
      fail("올릴 수 없어야 한다.");
    } on DioException catch (e) {
      expect(e.response?.statusCode, 400);
      expect(errorMessage(e, ""), isNotEmpty);
    } finally {
      file.parent.deleteSync(recursive: true);
    }
  });
}
