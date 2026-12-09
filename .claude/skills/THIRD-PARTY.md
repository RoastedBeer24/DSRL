# 외부에서 가져온 스킬

프로젝트 스킬 중 아래 네 개는 공개 레포에서 가져와 일부 수정한 것이다. 각 폴더에 원본 라이선스 사본(`LICENSE`)이 있다.

| 스킬 | 출처 | 가져온 커밋 | 라이선스 |
|---|---|---|---|
| `pixel-art` | omer-metin/skills-for-antigravity `skills/pixel-art` | e8dcf4e | Apache-2.0 |
| `pixel-art-sprites` | omer-metin/skills-for-antigravity `skills/pixel-art-sprites` | e8dcf4e | Apache-2.0 |
| `game-design` | omer-metin/skills-for-antigravity `skills/game-design` | e8dcf4e | Apache-2.0 |
| `game-engine` | github/awesome-copilot `skills/game-engine` | a797652 | MIT |

## 수정한 내용

- 네 스킬 모두 `SKILL.md`의 `description`을 이 프로젝트 용도에 맞게 좁혀 다시 썼다. 원본은 "game" 같은 단어만 나와도 불러오게 돼 있었다.
- `pixel-art`, `pixel-art-sprites`, `game-design`: "사용자 요청이 참고 문서와 어긋나면 바로잡으라"는 문구를 빼고, `CLAUDE.md`와 `docs/GDD.md`가 우선한다는 문구로 바꿨다. `references/`는 원본 그대로다.
- `game-engine`: 2D Canvas와 관련된 파일만 남겼다. 뺀 파일은 `references/`의 `3d-web-games.md`, `web-apis.md`, `game-publishing.md`, `terminology.md`와 `assets/`의 `paddle-game-template.md`, `2d-maze-game.md`, `2d-platform-game.md`, `gameBase-template-repo.md`다. `SKILL.md`의 표에서 해당 줄을 지우고 프로젝트 안내 문구를 넣었다.

## 직접 만든 스킬

`pixellab`, `playtest`는 이 프로젝트에서 직접 작성했다. `pixelfx`는 pixelfx 레포의 스킬이다.
