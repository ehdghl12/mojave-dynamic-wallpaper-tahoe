# Mojave Dynamic Desktop for macOS Tahoe

<p align="center">
  <img src="ss.gif" width="800">
</p>

> 이 프로젝트는 **macOS Mojave(모하비)**에서 처음 선보였던 **Dynamic Wallpaper**를 최신 macOS 환경에서 다시 사용할 수 있도록 재구현한 프로젝트입니다.

> 과거 버전의 macOS에서는 원본 `Mojave.heic` 파일을 별도의 작업 없이 바로 **Dynamic Wallpaper**로 사용할 수 있었지만, 최신 macOS에서는 같은 파일이 일반 정적 배경화면으로 인식되는 경우가 있습니다.

> 확인 결과, 원본 **Mojave Dynamic Wallpaper**의 16개 프레임과 Solar 기반 메타데이터는 그대로 유지되고 있었고, 최신 macOS의 ImageIO를 이용해 다시 패키징하면 정상적인 **Dynamic Wallpaper**로 인식시킬 수 있다는 것을 확인했습니다.

> 우리는 이 문제를 해결했습니다.

> 아래 지침에 따라 원본 `Mojave.heic`을 변환하면, 별도의 서드파티 앱이나 백그라운드 프로그램 없이 macOS 기본 **Dynamic Wallpaper**와 동일한 방식으로 동작합니다.

- 16개의 원본 Mojave 프레임 유지
- 현재 위치와 태양 위치를 기반으로 자동 전환
- 별도의 앱 실행 불필요
- 백그라운드 서비스 불필요
- macOS의 기본 WallpaperAgent가 직접 처리


> 아래 적용 방법을 따라 진행하세요.

> 1.`Mojave.heic`를 준비하세요. 

> 2. `Mojave.heic`를 다음 위치에 복사합니다.
```text
~/Library/Application Support/com.apple.mobileAssetDesktop/
```
<br/>


> 3.`Mojave-Tahoe-Dynamic.command`를 실행하세요</br>


> 4. 새로 변환된 Mojave-Tahoe-Dynamic.heic를 적용하세요
```bash
osascript -e 'tell application "System Events" to tell every desktop to set picture to "'"$HOME/Pictures/Mojave-Tahoe-Dynamic.heic"'"'
```
<br/>


> 5. 시스템 재부팅 혹은 아래 명령을 실행하세요
```bash
killall WallpaperAgent
```
<br/>


> 6. 시스템 설정에서 바뀐 배경화면을 확인하세요
<p align="center">
  <img src="ss.png" width="800">
</p>
