# 빌드와 배포

## 흐름

1. 브랜치에 푸시하면 GitHub Actions(`build`)가 exe·apk·업데이트 묶음을 만들어 그 실행의 **Artifacts** 에 올린다 (확인용).
2. `main` 에 푸시하면 같은 것을 배포 레포 **`dsrl-releases`** 의 Releases 에 `v<빌드 번호>` 로 올린다.
3. 설치된 게임은 켤 때마다 `…/releases/latest/download/manifest.json` 을 보고, 바뀐 묶음만 받아 적용한다. 묶음은 코드·인물 한 명·이펙트 종류·곡 단위로 잘게 나뉘어 있다(`docs/ARCHITECTURE.md` '업데이트'). 바뀌지 않은 묶음은 지난 배포의 주소를 그대로 가리키므로 **지난 Releases 를 지우지 않는다.**

빌드 번호는 Actions 실행 번호 + 100 이다. 코옵은 빌드 번호가 같은 기기끼리만 된다.

## 처음 한 번 해 둘 것

1. **배포 레포를 공개로 바꾼다.** `dsrl-releases` → Settings → General → 맨 아래 Change visibility → Public. (공개여야 플레이어가 받을 수 있다.)
2. **배포용 토큰.** GitHub → Settings → Developer settings → Fine-grained tokens 에서 `dsrl-releases` 한 곳에 Contents: Read and write 권한을 준 토큰을 만든다. `dsrl` 레포 → Settings → Secrets and variables → Actions 에 `RELEASES_TOKEN` 으로 넣는다.
3. **apk 서명 키.** 한 번 만든 키를 계속 써야 덮어 설치가 된다. 잃어버리면 기존 사용자는 지웠다 다시 깔아야 한다.
   ```
   keytool -genkeypair -v -keystore dsrl.keystore -alias dsrl -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 dsrl.keystore      # macOS 는 base64 -i dsrl.keystore
   ```
   출력과 별칭·비밀번호를 시크릿 `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_USER`, `ANDROID_KEYSTORE_PASSWORD` 로 넣는다. 키 파일은 레포에 넣지 않는다.

시크릿이 없으면: 토큰이 없을 때는 배포 단계를 건너뛰고, 서명 키가 없을 때는 임시 키로 서명한다(그 apk 는 다음 빌드로 덮어 설치할 수 없다).

## 묶음으로 못 바꾸는 것

아래를 바꾸면 exe·apk 를 새로 받아야 한다. `boot/build.json` 의 `app` 을 1 올려 배포하면, 예전 설치본은 켤 때 "새 버전" 안내와 내려받기 페이지 링크를 띄운다.

- `boot/` 안의 스크립트, `project.godot`, 앱 아이콘·이름·권한
- Godot 버전 (워크플로의 `GODOT_VERSION`)

## 내 컴퓨터에서 직접 만들기

Godot 4.7.2 에디터로 레포를 열고 프로젝트 → 내보내기에서 Windows Desktop / Android 를 고른다. Android 는 에디터 설정에 Android SDK 와 JDK 17 경로, 서명 키가 필요하다.

## 주의

- Windows exe 는 코드 서명이 없어 처음 실행할 때 SmartScreen 경고가 뜬다 ("추가 정보 → 실행").
- 코옵은 처음 방을 열 때 Windows 방화벽 허용 창이 뜬다. 허용해야 다른 기기가 들어올 수 있다.
