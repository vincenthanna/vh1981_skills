프롬프트를 자연어로 검색한다.

## 검색어

$ARGUMENTS

## 작업

1. `${CLAUDE_PLUGIN_ROOT}/CATALOG.md` 를 읽는다. 이 플러그인의 명령, agent, 템플릿과 repo 의 `prompts/` 를 모은 색인이다. repo checkout 에만 있는 항목은 경로가 repo 루트 기준이며, 그 파일이 없으면 "repo checkout 에서만 볼 수 있다"고 알린다.
2. 검색어의 의미와 관련된 프롬프트를 찾는다. (태그가 아닌 설명 기반 매칭)
3. 관련도 높은 순으로 출력한다.
4. templates > skills > archive 순으로 우선 표시한다.

## 출력 형식

관련 프롬프트를 구분하여 출력:
- **Templates**: 바로 복사해서 사용 가능한 템플릿
- **Skills**: /명령으로 호출 가능한 스킬
- **Archive**: 참고용 원본 프롬프트 (있으면)

각 항목은 파일 경로 + 한 줄 설명.
