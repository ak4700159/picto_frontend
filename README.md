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

- **지도**: 지도를 축소하면 시·도와 시·군·구별 대표 사진을 보여 줍니다. 확대하면 내 위치에서 반경 5km 안의 공유 사진을 보여 줍니다. 두 가지 모두 기간과 태그로 골라 볼 수 있습니다. 내 사진과 폴더 사진도 함께 표시할 수 있고, 가까이 있는 사진은 마커 하나로 묶습니다.
- **사진 업로드**: 갤러리에서 고른 사진을 현재 위치나 미리 저장한 위치에 올립니다. 서버가 유해 사진, 합성 사진, AI 생성 사진, 사람이 나온 사진, 글자가 많은 사진을 걸러 내고, 통과한 사진에는 태그를 자동으로 붙입니다. 다른 사용자에게 공유할지는 올릴 때 선택합니다.
- **위치 저장**: 현재 위치를 최대 5개까지 저장해 두고, 나중에 그 위치로 사진을 올립니다.
- **폴더**: 폴더를 만들고 이메일로 친구를 초대해 사진을 함께 모읍니다. 폴더마다 실시간 채팅을 할 수 있고, 초대를 받으면 푸시 알림이 옵니다.
- **캘린더**: 폴더에 있는 사진을 날짜별로 모아 봅니다.
- **챗봇 픽토리**: 사진 평가, 두 사진 비교, 사진 검색, 촬영 관련 질문을 할 수 있습니다.
- **사진 편집**: 사진을 업스케일링하거나 불필요한 대상을 지웁니다. 결과는 갤러리에 저장할 수 있습니다.
- **프로필**: 별칭, 한 줄 소개, 프로필 사진을 바꾸고 좋아요를 누른 사진을 모아 봅니다. 지도에 표시할 사진 종류도 여기서 정합니다.

## 기술 스택

| 구분 | 사용 기술 |
|---|---|
| 프레임워크 | Flutter, Dart |
| 상태 관리와 화면 이동 | GetX |
| 서버 통신 | Dio (REST), stomp_dart_client (STOMP, SockJS) |
| 지도와 위치 | google_maps_flutter, google_maps_cluster_manager_2, geolocator, Kakao Local API |
| 기기 저장소 | Hive (챗봇 대화, 편집 결과), SharedPreferences (로그인 정보, 마커 설정) |
| 알림 | Firebase Cloud Messaging, flutter_local_notifications |

## 시작하기

### 1. 준비물

- Flutter 3.29 이상 (Dart 3.7 이상)
- Android SDK와 JDK 17, Android 기기 또는 에뮬레이터
- Firebase 프로젝트, Google Maps API 키, Kakao REST API 키
- 실행 중인 [picto_backend](https://github.com/ak4700159/picto_backend) 서버

현재 Android만 설정되어 있습니다. iOS, 웹, 데스크톱 폴더는 있지만 지도 키와 권한 같은 설정이 되어 있지 않습니다.

### 2. 설정 파일 만들기

아래 파일은 키와 서버 주소가 들어 있어 저장소에 올리지 않습니다. 저장소를 내려받은 뒤 직접 만들어야 합니다.

**`.env`** (프로젝트 최상위 폴더)

```dotenv
PROCESSOR_IP=<PhotoPreProcessor 서버 주소>
COMFYUI_IP=<사진 편집 서버 주소>
KAKAO_API_KEY=<Kakao REST API 키>
```

서버 주소는 `http://`와 포트 번호를 빼고 IP나 도메인만 적습니다.

**`android/local.properties`**

기존 내용은 그대로 두고 아래 한 줄을 추가합니다. 파일이 없으면 새로 만들며, `flutter.sdk` 값은 Flutter가 빌드할 때 채워 줍니다.

```properties
google.map.key=<Google Maps API 키>
```

**`lib/firebase_options.dart`와 `android/app/google-services.json`**

[FlutterFire CLI](https://firebase.google.com/docs/flutter/setup)로 Firebase 프로젝트를 연결하면 두 파일이 만들어집니다. Android 패키지 이름은 `com.example.picto_frontend`입니다.

```bash
flutterfire configure
```

### 3. 서버 주소 바꾸기

`lib/config/app_config.dart`의 `AppConfig.ip` 값을 사용할 백엔드 서버 주소로 바꿉니다. 이 값도 `http://`와 포트 번호 없이 적습니다.

### 4. 실행

```bash
flutter pub get
flutter run
```

Hive 모델(`lib/models`의 `@HiveType` 클래스)을 수정했다면 어댑터 코드를 다시 생성합니다.

```bash
dart run build_runner build --delete-conflicting-outputs
```

처음 실행하면 지도에 사진이 보이지 않을 수 있습니다. 다음 두 가지를 확인해 주세요.

- 마커 노출 옵션은 처음에 모두 꺼져 있습니다. **프로필 > 마커 노출 옵션**에서 표시할 사진 종류를 켠 뒤, 지도를 현재 위치에서 500m 이상 옮깁니다. 확대하거나 축소만 해서는 사진이 나타나지 않을 수 있습니다.
- 가입 직후에는 관심 태그가 `돼지` 하나, 기간이 `한달`로 정해져 있습니다. 다른 사용자의 사진을 보려면 지도 위쪽의 `#` 버튼을 눌러 `고양이`, `산`처럼 보고 싶은 태그를 추가하고, 오른쪽 위의 체크 버튼으로 저장합니다. 태그는 [서버가 붙이는 이름](https://github.com/ak4700159/picto_backend#사진-업로드)과 똑같이 입력해야 합니다. 필요하면 기간도 바꿉니다.

## 연동 서버

| 서버 | 포트 | 주소 설정 | 용도 |
|---|---|---|---|
| UserManager | 8081 | `AppConfig.ip` | 회원가입, 로그인, 프로필, 필터와 태그 |
| FolderManager | 8082 | `AppConfig.ip` | 폴더, 초대, FCM 토큰 등록 |
| PhotoManager | 8083 | `AppConfig.ip` | 주변 사진, 지역 대표 사진, 좋아요 |
| SessionScheduler | 8084 | `AppConfig.ip` | 현재 위치와 공유한 사진 정보 전송 |
| ChattingScheduler | 8085 | `AppConfig.ip` | 폴더 채팅 |
| PhotoStore | 8086 | `AppConfig.ip` | 사진 다운로드와 삭제, 위치 저장 |
| PhotoPreProcessor | 8087 | `.env`의 `PROCESSOR_IP` | 사진 업로드와 검증 |
| 챗봇 서버 | 8089 | `AppConfig.ip` | 챗봇 픽토리 |
| 사진 편집 서버 | 5001 | `.env`의 `COMFYUI_IP` | 업스케일링, 불필요한 대상 제거 |

챗봇 서버와 사진 편집 서버는 picto_backend 저장소에 포함되어 있지 않습니다. 앱은 ComfyUI 기본 API가 아닌 별도 API(`/upload/upscale`, `/upload/inpaint`)를 호출하므로, ComfyUI만 설치해서는 사진 편집 기능을 사용할 수 없습니다.

## 프로젝트 구조

화면은 기능별 폴더로 나누고, 화면(`*_screen.dart`)과 상태를 관리하는 GetX 컨트롤러(`*_view_model.dart`)를 분리했습니다.

```text
lib
├── main.dart               # 앱 시작점
├── page_router.dart        # 화면 경로
├── push_notification.dart  # 푸시 알림 처리
├── theme.dart              # 앱 테마
├── config                  # 서버 주소, 앱 설정, GetX 컨트롤러 등록
├── models                  # 데이터 모델
├── screens
│   ├── splash              # 권한 요청, 자동 로그인, 앱 소개
│   ├── login               # 로그인, 회원가입
│   ├── map                 # 지도, 마커, 기간과 태그 필터
│   ├── upload              # 사진 업로드
│   ├── photo               # 사진 상세 보기
│   ├── folder              # 폴더, 초대, 채팅
│   ├── calendar            # 캘린더
│   ├── bot                 # 챗봇 픽토리
│   ├── comfyui             # 사진 편집
│   └── profile             # 프로필과 옵션
├── services                # 서버별 API와 WebSocket 클라이언트
├── utils                   # 위치, 날짜, 입력 검증 등 공통 함수
└── widgets                 # 공통 위젯
```
