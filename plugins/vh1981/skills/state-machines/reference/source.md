# 암시적 상태 머신을 찾는 디버깅 프롬프트 (영상 정리)

AI 코딩 에이전트에게 "내 앱에 있는 모든 암시적 상태 머신을 찾아 줘"라고 시키면, 테스트로는 잘 잡히지 않는 상태 전환 버그를 찾는 데 도움이 된다는 79초짜리 영상이다. 상태 변경 규칙이 여러 함수에 흩어져 있으면 정의한 적 없는 상태 머신이 생기고, 앱이 일어날 수 없다고 믿었던 상태에 빠진다. 에이전트가 그린 상태 머신에서 가능하다고 생각해 본 적 없는 전환을 찾는 것이 사용법이다. 이 문서는 영상의 주장을 옮긴 것이고, 이 저장소에서 프롬프트를 실제로 돌려 본 결과는 없다.

## 출처

| 항목 | 값 |
|---|---|
| 제목 | 10/10 prompt for debugging. |
| 채널 | Arjay McCandless |
| 게시일 | 2026-11-10 |
| 길이 | 79초 |
| 주소 | https://www.youtube.com/watch?v=Kfg1XeS8o-w |
| 정리 근거 | 유튜브 자동 생성 영어 자막(`en-orig`)과 자동 번역 한국어 자막. 영상 화면은 보지 않았다 |
| 정리한 날 | 2026-11-23 |

## 프롬프트

```text
Find all the implicit state machines in my app.
```

영상은 이 프롬프트가 개발자 사이에서 퍼지고 있다고 소개한다.

## 내용

### 상태 머신

상태 머신은 소프트웨어가 가질 수 있는 상태와 그 상태 사이를 이동하는 규칙을 적은 것이다. 영상은 거의 모든 애플리케이션이 상태 머신으로 가득 차 있다고 말한다.

### 명시적 상태 머신

이커머스 앱이라면 주문이 아래 순서로 넘어가는 과정과 그 규칙을 한곳에 정의한 것이 명시적 상태 머신이다.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> pending
    pending --> paid
    paid --> shipped
    shipped --> delivered
    delivered --> [*]
```

### 암시적 상태 머신

대부분의 개발자는 코드를 그렇게 쓰지 않는다. 과정의 각 부분을 처리하는 함수를 따로 작성하고, 상태가 어떻게 바뀌는지에 대한 규칙은 그 함수들에 흩어진다. 상태 머신을 정의한 적은 없지만 흩어진 규칙들이 사실상 상태 머신을 만든다. 이것을 암시적 상태 머신이라고 부른다.

### 생기는 버그

규칙이 코드베이스 곳곳에 흩어져 있으면 앱이 이상한 상태에 빠지기 쉽다. 영상이 든 예는 두 가지다.

- 결제되기 전에 주문이 배송된다.
- 두 함수가 같은 주문을 동시에 바꾸려 한다.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> pending
    pending --> paid
    paid --> shipped
    shipped --> delivered
    pending --> shipped: 결제 전 배송 (의도하지 않은 전환)
```

### 찾기 어려운 이유

개별 함수는 각각 완벽하게 동작할 수 있고, 단위 테스트는 아마 모두 통과한다. 예상하지 못한 경로를 전부 테스트하지 않는 한 통합 테스트도 아마 통과한다. 영상은 이 부분을 단정이 아니라 추측("might", "probably")으로 말한다.

### 사용법

1. 에이전트에게 코드베이스와 위 프롬프트를 준다.
2. 기존 상태 머신을 모두 그려 달라고 한다.
3. 결과를 자세히 보고, 가능하다고 생각해 본 적 없는 전환을 찾는다.

## 자막 검증

한국어 자동 번역 자막으로 먼저 정리한 뒤, 영어 원문 자동 자막과 한 문장씩 대조했다. 위 내용은 모두 원문과 일치한다.

| 항목 | 영어 원문 |
|---|---|
| 프롬프트 | "Find all the implicit state machines in my app." |
| 상태 머신 정의 | "describes the different states that your software can be in and the rules for moving between those states" |
| 이커머스 예시 | "orders start as pending, then they become paid for, then shipped, then delivered" |
| 암시적 상태 머신 | "we've never explicitly defined a state machine, we've created one through all these scattered rules" |
| 버그 예시 | "allows an order to be shipped before it's paid for, or maybe two functions try to alter an order at the same time" |
| 찾기 어려운 이유 | "every single individual function might work perfectly and all your unit tests are probably passing" |
| 사용법 | "ask it to map out all those existing state machines. Then take a deep look at it and look for all the transitions that you never thought were possible" |
