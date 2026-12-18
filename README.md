# 현명런! — 현명이의 달콤 모험

Godot 4.8 기반 가로 화면 2D 러너 게임입니다. 태권도를 좋아하는 현명이를 위해 점프·2단 점프·정권치기를 핵심 액션으로 만들었습니다.

## 현재 버전

- v0.1.9 가족용 플레이어블 (현명이 캐릭터·타이틀·인트로·아이콘·스테이지 선택, 콤보·피버·아슬아슬 보너스)
- 인트로: 달려오기 → 초코대왕 등장 → 정권치기 → 하늘로 뿅! → 타이틀
- 점프 버튼 하나로 점프와 2단 점프, 정권 버튼 하나로 블록 파괴와 몬스터 격퇴
- 설정에서 점프·정권 버튼 좌우 위치 교체 가능, 저장됨
- 10스테이지 맵, 스테이지별 배경·속도·패턴·별 기록
- 주인공 얼굴은 임시 표정 사용. 현명이 사진 표정 세트로 교체할 수 있게 얼굴 레이어 분리

## 실행

```bash
godot --path godot
```

## 검증

```bash
godot --headless --path godot -- --autoplay
godot --path godot --resolution 1280x720 -- --screenshot-title=/tmp/hyeonmyeong-title.png
godot --path godot --resolution 1280x720 -- --screenshot-game=/tmp/hyeonmyeong-game.png
```

## 저장소 운영

- 중간 마일스톤은 APK 빌드 후 로컬 Git 커밋만 합니다.
- 원격 저장소 추천 이름은 `zeroxy/hyeonmyeong-run`입니다.
- 최종본만 원격에 푸시해 동기화합니다.
- 현명이 얼굴 사진이 들어간 빌드와 원본 사진은 공개 저장소에 올리지 않습니다.

## GitHub 스냅샷 안내

이 저장소의 첫 커밋은 텍스트 파일 스냅샷입니다. 이미지·사운드·폰트 등 바이너리 에셋과 로컬 커밋 히스토리(v0.1.0~v0.1.9 태그 포함)는 GitHub 커넥터 제한으로 포함되지 않았습니다. 완전한 히스토리는 `hmrun-history-v0.1.9.bundle`로 복원할 수 있습니다.

```bash
git clone hmrun-history-v0.1.9.bundle hmrun
cd hmrun
git remote add origin https://github.com/zeroxy/hmrun.git
git push -u origin main --tags
```

현명이 얼굴·캐릭터·타이틀·인트로·아이콘 등 가족용 에셋은 `custom/` 폴더에 두어 Git에서 제외합니다.
