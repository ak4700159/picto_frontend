<p align="center">
  <img src="assets/images/picto_logo.png" alt="PICTO 로고" width="140">
</p>

<h1 align="center">PICTO</h1>

<p align="center">지도 위에 사진을 기록하고 공유하는 위치 기반 사진 앱</p>

컴퓨터공학 캡스톤 디자인으로 만든 **PICTO**의 Flutter 앱 저장소입니다. 사진을 장소와 함께 저장하고, 지도에서 지역별 대표 사진과 내 주변 사진을 찾아보고, 공유 폴더에서 친구와 사진을 모으며 대화할 수 있습니다.

- 서버 저장소: [picto_backend](https://github.com/ak4700159/picto_backend)

## 앱 소개

<p align="center">
  <img src="assets/images/guide1.png" alt="일상 속 지나가는 순간을 기록하는 지도 화면" width="200">
  <img src="assets/images/guide2.png" alt="동물과 풍경 사진을 다른 사용자와 공유" width="200">
  <img src="assets/images/guide4.png" alt="공유 폴더에서 사진을 모으고 대화" width="200">
  <img src="assets/images/guide3.png" alt="업스케일링과 인페인팅으로 사진 편집" width="200">
</p>

앱을 처음 실행하면 나오는 소개 화면이며, 실제 화면과 일부 다를 수 있습니다.

## 주요 기능

아래쪽 메뉴에서 픽토리, 사진 편집, 지도, 폴더, 프로필로 옮겨 다닙니다. 앱을 켜면 지도가 먼저 나옵니다.

- **지도**: 지도를 축소하면 시·도와 시·군·구별 대표 사진을 보여 줍니다. 내 위치 근처를 확대하면 반경 5km 안의 공유 사진을, 다른 곳을 확대하면 읍·면·동별 대표 사진을 보여 줍니다. 모두 정렬, 기간, 태그로 골라 볼 수 있습니다. 내 사진과 폴더 사진도 함께 표시하며, 가까이 있는 사진은 마커 하나로 묶고 몇 장인지 보여 줍니다.
- **사진 올리기**: 갤러리에서 고른 사진을 현재 위치나 미리 저장한 위치에 올립니다. 서버가 유해 사진, 사람이 나온 사진, 글자가 많은 사진을 걸러 내고, 통과한 사진에는 태그를 자동으로 붙입니다. 서버에 학습한 가중치 파일을 넣으면 합성 사진과 AI 생성 사진도 걸러 냅니다. 다른 사용자에게 공유할지는 올릴 때 선택합니다.
- **위치 저장**: 현재 위치를 최대 5개까지 저장해 두고, 나중에 그 위치로 사진을 올립니다.
- **폴더**: 폴더를 만들고 이메일로 친구를 초대해 사진을 함께 모읍니다. 올린 사진은 사진 화면의 메뉴에서 여러 폴더에 한꺼번에 담습니다. 폴더마다 실시간 채팅을 할 수 있고, 초대를 받으면 푸시 알림이 옵니다.
- **캘린더**: 폴더에 있는 사진을 날짜별로 모아 봅니다. 날짜를 길게 누르면 기간을 고를 수 있습니다.
- **챗봇 픽토리**: 사진 평가, 두 사진 비교, 사진 검색, 촬영 관련 질문을 할 수 있습니다. 답을 받지 못한 질문은 다시 보낼 수 있습니다.
- **사진 편집**: 사진의 화질을 높이거나 필요 없는 대상을 지웁니다. 편집 전과 후를 밀어서 비교하고, 결과를 갤러리에 저장할 수 있습니다.
- **프로필**: 닉네임, 소개, 대표 사진을 바꾸고 좋아요를 누른 사진을 모아 봅니다. 지도에 표시할 사진 종류도 여기서 정합니다.

## 기술 스택

| 구분 | 사용 기술 |
|---|---|
| 프레임워크 | Flutter, Dart |
| 상태 관리와 화면 이동 | GetX |
| 서버 통신 | Dio (REST), stomp_dart_client (STOMP, SockJS) |
| 지도와 위치 | google_maps_flutter, google_maps_cluster_manager_2, geolocator |
| 기기 저장소 | Hive (계정별 챗봇 대화와 편집 결과), SharedPreferences (로그인 정보, 마커 설정) |
| 알림 | Firebase Cloud Messaging, flutter_local_notifications |

## 시작하기

### 1. 준비물

- Flutter 3.29부터 3.32까지 (Dart 3.7, 3.8). 더 새로운 버전에서는 `flutter pub get`이 실패하므로 [Flutter SDK 보관함](https://docs.flutter.dev/install/archive)에서 3.32.8을 받습니다.
- Android SDK와 JDK 17, Android 기기 또는 에뮬레이터
- Google Maps API 키
- 실행 중인 [picto_backend](https://github.com/ak4700159/picto_backend) 서버
- (선택) Firebase 프로젝트. 푸시 알림을 받을 때만 필요합니다.

현재 Android만 설정되어 있습니다. iOS, 웹, 데스크톱 폴더는 있지만 지도 키와 권한 같은 설정이 되어 있지 않습니다.

### 2. 설정 파일 만들기

아래 파일은 키와 서버 주소가 들어 있어 저장소에 올리지 않습니다. 저장소를 내려받은 뒤 직접 만들어야 합니다.

**`.env`** (프로젝트 최상위 폴더, 필수)

`.env.example`을 복사해 만듭니다. 이 파일이 없으면 앱이 빌드되지 않습니다.

| 이름 | 뜻 |
|---|---|
| `SERVER_URL` | PICTO 서버 주소. 에뮬레이터에서는 `http://10.0.2.2:8000`, 휴대폰에서는 서버를 켠 PC의 내부 IP(예: `http://192.168.0.10:8000`) |
| `CHATBOT_URL` | 챗봇 서버 주소. 비워 두면 챗봇만 쓸 수 없습니다. |
| `COMFYUI_URL` | 사진 편집 서버 주소. 비워 두면 사진 편집만 쓸 수 없습니다. |

주소를 바꾸면 앱을 다시 빌드해야 합니다. 휴대폰에서 접속이 안 되면 휴대폰과 PC가 같은 Wi-Fi에 있는지, PC 방화벽이 8000번 포트를 막지 않는지 확인하세요.

**`android/local.properties`** (지도를 보려면 필수)

기존 내용은 그대로 두고 아래 한 줄을 추가합니다. 파일이 없으면 새로 만들며, `flutter.sdk` 값은 Flutter가 빌드할 때 채워 줍니다.

```properties
google.map.key=<Google Maps API 키>
```

**`android/app/google-services.json`** (선택)

Firebase 콘솔에서 Android 앱(패키지 이름 `com.example.picto_frontend`)을 등록하고 내려받은 파일을 넣으면 폴더 초대 푸시 알림이 켜집니다. 파일이 없으면 알림만 꺼지고 앱은 그대로 동작합니다. 서버에도 Firebase 서비스 계정 키를 넣어야 합니다.

**`android/key.properties`** (스토어에 올릴 때만)

`storeFile`, `storePassword`, `keyAlias`, `keyPassword`를 적으면 릴리스 빌드에 이 키로 서명합니다. 파일이 없으면 디버그 키로 서명합니다.

### 3. 실행

```bash
flutter pub get
flutter run
```

Hive 모델(`lib/models`의 `@HiveType` 클래스)을 수정했다면 어댑터 코드를 다시 생성합니다.

```bash
dart run build_runner build --delete-conflicting-outputs
```

가입 직후에는 관심 태그가 `돼지` 하나, 기간이 `한 달`로 정해져 있어 지도에 다른 사용자의 사진이 거의 보이지 않습니다. 지도 위쪽의 `태그`를 눌러 보고 싶은 태그를 고르고 저장합니다. 필요하면 기간도 바꿉니다.

### 4. 시험

```bash
flutter analyze
flutter test
```

서버 없이 토큰 재발급, 지도와 태그, 폴더와 초대, 채팅 화면, 챗봇 답변, 팝업, 입력 검증, 사진 기억하기를 확인합니다. 응답이 늦거나 실패할 때, 기다리는 동안 화면이나 계정을 바꿀 때도 시험합니다.

서버와 통신하는 시험은 서버를 켜고 주소를 알려 준 때만 실행됩니다. 시험용 계정과 사진을 만들므로 개발용 서버에서만 실행하세요.

```bash
flutter test test/server_test.dart --dart-define=PICTO_URL=http://localhost:8000 --dart-define=MAIL_URL=http://localhost:8025
```

## 연동 서버

PICTO 서버는 주소 하나(`SERVER_URL`)로 접속합니다. 서버의 Caddy가 요청 주소를 보고 알맞은 서비스로 넘깁니다.

| 서버 | 앱의 코드 | 용도 |
|---|---|---|
| UserManager | `services/user_manager_service` | 회원가입, 로그인, 프로필, 필터와 태그 |
| FolderManager | `services/folder_manager_service` | 폴더, 초대, FCM 토큰 등록 |
| PhotoManager | `services/photo_manager_service` | 주변 사진, 지역 대표 사진, 좋아요, 조회수 |
| SessionScheduler | `services/session_scheduler_service` | 현재 위치 전송, 근처에 새로 공유된 사진 받기 |
| ChattingScheduler | `services/chatting_scheduler_service` | 폴더 채팅 |
| PhotoStore | `services/photo_store_service` | 사진 다운로드와 삭제, 위치 저장, 주소 조회 |
| PhotoPreProcessor | `services/pre_processor_service` | 사진 업로드와 검증 |
| 챗봇 서버 | `services/chatbot_manager_service` | 챗봇 픽토리 (`CHATBOT_URL`) |
| 사진 편집 서버 | `services/comfyui_manager_service` | 업스케일링, 불필요한 대상 제거 (`COMFYUI_URL`) |

로그인하면 받는 토큰을 모든 요청에 붙이고, 토큰이 만료되면 `services/api_client.dart`가 새로 받아 요청을 다시 보냅니다.

챗봇 서버와 사진 편집 서버는 picto_backend 저장소에 포함되어 있지 않습니다. 앱은 ComfyUI 기본 API가 아닌 별도 API(`/upload/upscale`, `/upload/inpaint`)를 호출하므로, ComfyUI만 설치해서는 사진 편집 기능을 사용할 수 없습니다.

## 프로젝트 구조

화면은 기능별 폴더로 나누고, 화면(`*_screen.dart`)과 상태를 관리하는 GetX 컨트롤러(`*_view_model.dart`)를 분리했습니다.

```text
lib
├── main.dart               # 앱 시작점
├── page_router.dart        # 화면 경로
├── push_notification.dart  # 푸시 알림 처리
├── theme.dart              # 색, 모서리, 글자, 버튼, 입력칸의 모양
├── icon                    # 앱 전용 아이콘 글꼴
├── config                  # 서버 주소, 앱 설정, GetX 컨트롤러 등록
├── models                  # 데이터 모델
├── screens
│   ├── splash              # 권한 요청, 자동 로그인, 앱 소개
│   ├── login               # 로그인, 회원가입
│   ├── map                 # 지도, 마커, 정렬과 기간과 태그
│   ├── upload              # 사진 올리기
│   ├── photo               # 사진 상세 보기
│   ├── folder              # 폴더, 초대, 사진 담기, 채팅
│   ├── calendar            # 캘린더
│   ├── bot                 # 챗봇 픽토리
│   ├── comfyui             # 사진 편집
│   └── profile             # 프로필과 옵션
├── services                # 서버별 API와 WebSocket 클라이언트
├── utils                   # 날짜, 입력 검증, 팝업 등 공통 함수
└── widgets                 # 공통 위젯
```

## 화면을 고칠 때

화면마다 모양이 달라지지 않도록 아래 것을 먼저 쓰고, 없을 때만 새로 만듭니다.

- **색과 모서리**: `theme.dart`의 `PictoColors`, `PictoRadius`, `pagePadding`. 버튼과 입력칸은 테마가 모양을 정하므로 화면에서 따로 꾸미지 않습니다.
- **알림과 질문**: `utils/popup.dart`

  | 함수 | 쓰는 때 |
  |---|---|
  | `showMsgPopup` | 잘 끝난 일을 화면 아래에 잠깐 알릴 때 |
  | `showErrorPopup` | 하지 못한 일과 이유를 알릴 때 |
  | `showConfirmDialog` | 할지 말지 물을 때. 되돌릴 수 없는 일이면 `destructive: true` |
  | `showPictoSheet` | 아래에서 올라오는 창을 열 때 |

- **화면 닫기**: 서버의 응답을 기다린 뒤에는 `Get.back()` 대신 `utils/close_screen.dart`의 `closeScreen(context)`를 부릅니다. 그 사이에 알림을 눌러 다른 화면을 열었어도 이 화면만 닫습니다.
- **늦게 온 응답**: 요청하기 전에 `AuthSession().watchLogin()`으로 함수를 받아 두고, 응답이 온 뒤에 부릅니다. `false`이면 그 사이에 로그아웃한 것이므로 결과를 버립니다.
- **공통 위젯**: `widgets` 폴더

  | 위젯 | 쓰는 때 |
  |---|---|
  | `LoadingButton` | 서버에 보내는 버튼. 응답을 기다리는 동안 다시 눌리지 않습니다 |
  | `LoadingView`, `EmptyView` | 불러오는 중이거나, 보여 줄 것이 없거나, 불러오지 못했을 때 |
  | `PhotoThumbnail`, `UserAvatar` | 서버의 사진, 사용자의 대표 사진 |
  | `SectionTitle` | 구역의 제목과 개수 |

- **문구**: 화면의 글과 묻는 창(`showConfirmDialog`)은 "없어요", "삭제할까요?"처럼 해요체로 씁니다. 결과를 알리는 글(`showMsgPopup`, `showErrorPopup`)과 입력 오류는 "없습니다"처럼 합니다체로 씁니다.
- **태그**: 고를 수 있는 태그는 `models/photo_tag.dart`에 있습니다. 서버가 붙이는 태그([PhotoPreProcessor](https://github.com/ak4700159/picto_backend/tree/main/PhotoPreProcessor#태그))를 바꾸면 여기도 함께 바꿉니다.
