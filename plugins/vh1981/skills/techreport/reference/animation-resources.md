# 설명 애니메이션 제작 참고 자료 정리

## 요약

보고서 그림으로 설계, 동작, 흐름을 움직여 보여 줄 때 참고할 외부 스킬, 프롬프트, 라이브러리, 검사 방법을 모았다. 2026-11-26 에 공개 저장소를 직접 열어 확인했고, 확인하지 못한 것은 "미검증"으로 적었다.

가장 잘 통하는 방법은 대본과 정적 최종 그림을 먼저 만들고 움직임을 그 위에 덧씌우는 것이다.

재생은 라이브러리 없이 브라우저 기능으로 만든 단계 플레이어 하나로 통일한다. 검사는 단계마다 멈춰 찍은 화면을 눈으로 본다.

언제 움직이는지와 재생 시간 같은 규칙 자체는 이 스킬의 `SKILL.md` 2.5절이 정본이고, 이 문서는 도구와 근거만 담는다.

## 1. 그리는 순서

| 단계 | 할 일 | 근거 |
|---|---|---|
| 1. brief | 그림마다 네 줄을 먼저 쓴다. 주장(CLAIM, 읽는 사람이 남길 한 문장), 등장 요소(CAST, 상자와 입력·출력), 순서(STORY, 단계마다 한 줄), 뺀 것(CUTS) | animdiagram `references/storyboard.md`: "Brief (write this before any SVG)" |
| 2. 정적 최종 프레임 | 움직이는 요소를 모두 숨겨도 완결된 그림을 먼저 그린다. 이 그림이 print, reduced-motion, 재생 전의 모습이다 | animdiagram `checklist.md`: "With .pkt/.ring/.glow hidden the diagram is complete" |
| 3. 드러내는 순서 | 상자, 연결선, 라벨 순으로 드러내고, 지금 단계가 아닌 부분은 흐리게(opacity 0.35 안팎) 둔다 | iart-ai `skills/diagram-animation/SKILL.md`: "nodes → edges → labels" |
| 4. 흐름 | 입력이 경로를 따라가며 단계마다 바뀌는 값을 그 자리에 띄운다. 동시에 움직이는 흐름은 둘까지 | omkamal `animation-choreography.md`: "at most two concurrent threads of motion" |
| 5. 마무리 | 끝나면 완성된 그림으로 멈추고 1초 이상 머문다. 반복하지 않는다 | omkamal: "hold the complete diagram ≥ 1s (last frame = poster frame)" |

움직이는 부분이 많으면 한 장에 몰지 않는다. 앞 그림에 한 부분씩 더해 가는 누적 도식으로 나눈다(pstack `skills/teach/SKILL.md` 5단계: "each diagram redraws the last and adds a single part").

## 2. 시간과 양의 기준

| 항목 | 기준 | 출처 | 상태 |
|---|---|---|---|
| 단계 하나가 머무는 시간 | 0.5~1.5초. 새로 뜬 글자가 많으면 3어절에 약 1초 | iart-ai, pstack `ketchup-video` ("at least one second for each three words") | 검증됨. 한국어 3어절 기준은 우리 제안값이라 미검증 |
| 단계 수 | 12개 이하. 넘으면 그림을 나눈다 | SeeCode `references/motion.md`: "At most 12 steps" | 검증됨 |
| 자동 재생 길이 | 저절로 5초 넘게 움직이면 멈춤 수단이 있어야 한다 | WCAG 2.2.2 Pause, Stop, Hide | 검증됨 |
| 속도 곡선 | 이동하는 표식에만 linear, 나머지는 ease 계열 | omkamal | 검증됨 |
| 장식 움직임 | 멈춰 있는 내용에 glow, pulse, breathing 을 쓰지 않는다. 절마다 붙는 등장 효과는 AI 티로 읽힌다 | visual-explainer v0.8.1 SKILL.md, anthropics/skills `frontend-design` | 검증됨 |
| 이산 단계 | 사람은 사건을 단계로 나눠 받아들이므로 연속 동작보다 단계 전환이 잘 읽힌다 | Tversky, Morrison, Betrancourt 2002 | 미검증(2차 요약만 확인) |

## 3. 참고할 스킬과 저장소

| 저장소 | 별 (2026-11-26) | 가져올 것 | 단일 HTML 적합 |
|---|---|---|---|
| [nicobailon/visual-explainer](https://github.com/nicobailon/visual-explainer) | 약 11.3k | 움직일 때와 멈출 때의 기준, 대본 먼저("one claim per step"), stepper·replay 부품, 렌더 검사와 contact sheet | 적합 |
| [praveenvijayan/animdiagram](https://github.com/praveenvijayan/animdiagram) | 5 | brief 형식, 정적 SVG 위에 CSS keyframes 를 주입하는 방식, `check.py` 린트 | 매우 적합 |
| [iart-ai/explainer-video-skills](https://github.com/iart-ai/explainer-video-skills) `skills/diagram-animation` | 148 | 드러내는 순서, focus+context, 마스터 timeline 하나와 `?t=N` 으로 멈춰 찍기 | 적합 |
| [omkamal/animated-diagrams-skill](https://github.com/omkamal/animated-diagrams-skill) | 56 | 5막 구성(Establish, Build, Connect, Flow, Resolve), 동작별 시간·easing 표 | 플레이어는 적합 |
| [petekp/agent-skills](https://github.com/petekp/agent-skills) `explainer-visuals`, `explanatory-playground` | 10 | 개념 유형별 형식 고르기("Process/Flow → Stepped animation with scrubber"), 알고리즘 stepper | 적합 |
| [greensock/gsap-skills](https://github.com/greensock/gsap-skills) | 약 19.1k | timeline, label, seek 를 쓰는 법. delay 로 이어 붙이지 않는다 | GSAP 를 쓸 때만 |
| [yizhiyanhua-ai/fireworks-tech-graph](https://github.com/yizhiyanhua-ai/fireworks-tech-graph) `references/motion-effects.md` | 약 12.1k | 0번 프레임에는 상자만, 연결선은 의미 순서로. 결정성 검사(프레임 해시) | 규칙만 |
| [Aryanutkarsh/SeeCode](https://github.com/Aryanutkarsh/SeeCode) | 약 1.0k | 에이전트가 spec 만 쓰고 렌더러가 배치를 맡는 발상, 단계 상한 | 아이디어만(Node 렌더러, Google Fonts 의존) |
| [cursor/plugins pstack](https://github.com/cursor/plugins/tree/main/pstack) `teach`, `ketchup-video` | 미확인 | 누적 도식, 대본 먼저, 글자 수에 맞춘 머무는 시간 | 규칙만 |
| [anthropics/skills](https://github.com/anthropics/skills) `frontend-design`, `algorithmic-art` | 약 200.6k | 반응형 움직임과 장식 움직임의 구분, seed 를 고정한 재현성, 파라미터 슬라이더 | 규칙만 |

## 4. 구현 수단

기본은 라이브러리 없이 브라우저 기능으로 만든다. techreport 템플릿의 부품이 이 방식이다.

| 수단 | 쓰는 곳 | 크기와 라이선스 | 상태 |
|---|---|---|---|
| CSS `offset-path`, `stroke-dashoffset` | 표식이 경로를 따라가기, 선이 그려지기 | 0 | 검증됨(Baseline) |
| Web Animations API, `document.getAnimations()` | 단계 플레이어의 재생, 멈춤, 되감기. CSS 애니메이션까지 한 번에 다룬다 | 0 | 검증됨(Baseline) |
| SMIL (`<animate>`) | 작은 반복 없는 효과. `svg.setCurrentTime(N)` 으로 멈춰 찍을 수 있다 | 0 | 검증됨 |
| anime.js 4.5.0 | timeline, motion path 가 꼭 필요할 때만 인라인한다 | 약 118KB(gzip 40KB), MIT. `https://cdnjs.cloudflare.com/ajax/libs/animejs/4.5.0/anime.umd.min.js` | 검증됨 |
| Mermaid 12.3.0 `step:` | markdown 문서의 흐름도에서 단계별로 점이 엣지를 따라간다 | MIT. 렌더하는 쪽(GitHub, KB 웹서버)의 mermaid 버전을 먼저 확인한다 | 검증됨. GitHub 지원은 미검증 |
| D2 CLI `--animate-interval` | 보드를 차례로 바꾸는 SVG 를 빌드 시점에 만든다 | MPL-2.0. 출력 SVG 만 인라인 | 검증됨 |

쓰지 않는 것:

| 대상 | 이유 |
|---|---|
| GSAP 인라인 재배포 | 오픈소스가 아니고 재배포 조건이 문서에 분명하지 않다 |
| Lottie, Rive, Motion Canvas, Remotion, HyperFrames | 저작 도구나 빌드·영상 파이프라인이 필요해 단일 HTML 에 맞지 않는다. 영상을 요청받았을 때만 검토한다 |
| mermaid 런타임 인라인 | 약 5.5MB 다 |
| `repeat: -1`, `setInterval`, `Date.now` 로 구동 | 멈춰 찍는 검사가 결정적이지 않게 된다 |
| 프리릴리스(gsap 4 beta, anime.js 5 beta, mermaid 13 alpha) | API 가 바뀔 수 있다 |

## 5. 검사

| 검사 | 방법 | 출처 |
|---|---|---|
| 단계마다 스크린샷 | 각 그림의 단계마다 멈춰 찍고 한 장(contact sheet)으로 모아 본다. 라벨이 겹치거나 잘리지 않는지, 입구와 출구가 보이는지 본다 | visual-explainer, iart-ai |
| 멈추는 방법 | `document.getAnimations().forEach(a => { a.pause(); a.currentTime = t })`. SMIL 은 `svg.pauseAnimations(); svg.setCurrentTime(t)` | MDN, iart-ai |
| reduced-motion | `page.emulateMedia({ reducedMotion: 'reduce' })` 로 최종 그림이 바로 보이는지 본다 | Playwright 문서 |
| 폭 | 400px 폭과 데스크톱 폭에서 찍는다 | visual-explainer |
| 맥락 없는 독자 | 그림 설명과 라벨 글자만 작은 모델에게 주고 "무엇이 들어와서, 어떤 단계를 거쳐, 무엇이 나가는가"를 묻는다. 대본과 다르면 고친다 | `SKILL.md` §8, anthropics/skills `doc-coauthoring` 의 독자 테스트 |

위 표의 앞 네 줄은 `scripts/check-figures.sh` 가 한 번에 한다. 단계마다 멈춰 400px 와 1280px 에서 찍고, 움직임 줄이기와 JS 를 끈 화면을 찍어 `contact-sheet.png` 한 장으로 모은다. 같은 그림이 이어지는 단계, 잘린 라벨, 가로 스크롤, 숨은 최종 상태는 실패로 낸다. 쓰는 법과 항목은 `SKILL.md` §7 에 있다. 맥락 없는 독자 시험만 사람이나 subagent 가 한다.

```bash
bash scripts/check-figures.sh report.html
```

## 6. 애니메이션을 맡길 때 쓰는 프롬프트

subagent 나 다른 세션에 그림 하나를 맡길 때 아래를 그대로 붙인다. `<...>` 만 채운다.

```text
<대상> 이 어떻게 동작하는지 보여 주는 애니메이션 그림 하나를 인라인 SVG 로 만든다.
1. 그리기 전에 brief 를 쓴다. CLAIM: 읽는 사람이 남길 한 문장. CAST: 상자, 들어오는 것(모양과 개수), 나가는 것. STORY: 단계마다 한 줄, "무엇을 받아 무엇으로 바꾸는가". CUTS: 뺀 것.
2. 움직이는 요소 없이도 완결된 최종 그림을 먼저 그린다. 경로 시작에 들어오는 것, 끝에 나가는 것을 표시한다.
3. 그 위에 단계 애니메이션을 얹는다. 상자, 연결선, 라벨 순으로 드러내고, 지금 단계가 아닌 부분은 흐리게 한다. 단계마다 눈에 보이는 무언가가 바뀌어야 한다.
4. 재생 규칙은 techreport SKILL.md §2.5 를 따른다: 화면에 들어오면 한 번 재생, 단계마다 읽을 시간, 8초를 넘으면 이전/다음 버튼 단계 모드, 다시 보기 버튼, reduced-motion 이면 최종 그림.
5. 라벨은 사람이 부르는 말로 쓰고 식별자는 작은 글씨로 덧붙인다. 상자가 6개를 넘으면 누적 도식으로 나눈다.
6. 끝나면 techreport `scripts/check-figures.sh` 를 돌려 `problems` 가 빌 때까지 고치고, brief 와 함께 `contact-sheet.png` 경로를 보고한다.
```
