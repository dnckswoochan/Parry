# Parry! • 무검강호

먼저 검을 뽑지 않는 검객의 여정. 청죽림에서 천마전까지 여섯 관문을 돌파하는 한국어 2D 무협 RPG입니다.

## 플레이

흰 원이 안쪽 원에 닿아 금빛으로 바뀌면 패링을 한 번 누르세요. 너무 이르거나 늦으면 체력을 하나 잃습니다.

- 기본 판정 시간은 360ms에서 관문마다 44ms씩 줄어듭니다.
- 마지막 75ms의 절묘한 반격은 피해 2, 연속 성공 4회마다 추가 피해 1을 줍니다.
- 승리 후 금강공으로 체력을 1 늘리거나 명경심법으로 판정 시간을 12ms 늘립니다. 선택하면 다음 관문과 심법이 기기에 저장됩니다.
- 패배하면 같은 관문에 다시 도전합니다. 천마를 쓰러뜨리고 새 여정을 선택하면 저장된 성장이 초기화됩니다.

## Android 설치 및 개발

[Actions](../../actions/workflows/build.yml)에서 성공한 실행의 Artifacts 아래 Parry를 받아 압축을 풀고 app-release.apk를 설치하세요. 테스트 배포용으로 Flutter 기본 디버그 키를 사용합니다. 실행 환경마다 키가 달라질 수 있어 업데이트 시 기존 앱을 지우면 저장 기록도 삭제됩니다. 정식 배포 전에는 고정 서명 키를 설정하세요.

Flutter 3.29.3과 JDK 17을 사용합니다.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

결과 파일은 `build/app/outputs/flutter-apk/app-release.apk`입니다. 로컬 저장에 shared_preferences를 사용하며 WorkManager와 백그라운드 작업은 사용하지 않습니다. 게임은 오프라인에서 동작합니다.
