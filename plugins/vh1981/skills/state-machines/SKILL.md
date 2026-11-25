---
name: state-machines
description: 코드 곳곳에 흩어진 상태 변경 규칙이 만드는 암시적 상태 머신을 찾아 전환 표와 mermaid 상태도로 그리고, 의도하지 않은 전환, 동시 쓰기, 빠져나갈 수 없는 상태, 플래그 조합으로 생긴 이름 없는 상태를 file:line 근거와 재현으로 확인한다. 사용자가 부르지 않아도 쓴다. 먼저 쓰는 곳을 세는 빠른 점검을 하고, 쓰는 곳이 둘 이상일 때만 전체 절차로 간다. Use proactively when (1) debugging a bug where something reached a state believed impossible (shipped before paid, processed twice, job stuck, events out of order, status never changes), (2) optimizing code that changes ordering, concurrency, caching, batching, retries or async flow around a status/phase/flag field, (3) verifying, testing or reviewing a change (/verify, /pr-audit, code review, PR review) that writes such a field, (4) refactoring that moves state-changing code. Trigger phrases include "state-machines", "상태 머신", "암시적 상태 머신", "implicit state machine", "find all the implicit state machines", "상태 전환", "있을 수 없는 상태", "순서가 꼬였다", "중복 처리", "두 번 처리", "상태가 안 바뀐다", "멈춘 작업", "race condition", "동시 수정". Do NOT use for stateless code, UI layout, performance tuning that does not touch ordering or concurrency of state changes, or writing a new explicit state machine from a given spec.
---

# state-machines: 암시적 상태 머신 찾기

상태를 바꾸는 규칙이 여러 함수에 흩어져 있으면, 아무도 정의하지 않은 상태 머신이 생긴다.
함수 하나하나는 맞게 동작하고 단위 테스트도 통과한다. 그런데 함수들을 합친 머신에는 누구도 생각하지 않은 전환이 있다.
이 스킬은 그 머신을 전환 표와 그림으로 꺼내고, 생각하지 않은 전환이 실제로 일어나는지 확인한다.
출처는 `reference/source.md` 에 있다. 원래 프롬프트는 "Find all the implicit state machines in my app." 한 줄이다.

## 언제 쓰나

사용자가 부르지 않아도 아래 상황이면 쓴다. 상황마다 보는 곳이 다르다.

| 상황 | 이 스킬로 볼 것 | 시작 시점 |
|---|---|---|
| 디버깅 | 증상 상태(결제 전 배송, 두 번 처리, 멈춘 작업)에 들어가는 모든 전환을 거꾸로 따라간다 | 수정 전 |
| 최적화 | 병렬화, 캐싱, 배치, 비동기, 재시도, 호출 순서 변경이 새 전환이나 동시 쓰기를 만들었는지 본다 | 변경 전 표를 먼저 만들고, 변경 후 표와 비교 |
| 검증, 리뷰 | diff가 건드린 쓰는 곳만 표에 넣고, 새로 생기거나 없어진 전환을 표시한다. 금지 전환마다 테스트가 있는지 본다 | 테스트·리뷰 전 |
| 리팩터 | 코드를 옮기기 전과 후의 전환 표가 같은지 본다 | 옮기기 전 |

## 0단계: 빠른 점검

자동으로 불렀을 때는 이 단계부터 한다. 대부분 여기서 끝난다.

1. 다루는 코드에서 상태를 담는 필드를 하나씩 정한다. 1단계 표의 종류를 본다.
2. 필드마다 쓰는 곳을 grep 으로 센다. 읽는 곳은 세지 않는다.
3. 판정한다.

| 결과 | 판정 | 할 일 |
|---|---|---|
| 쓰는 곳이 한 곳이고, 그곳이 출발 상태를 검사한다 | 명시적 머신 | 한 줄로 보고하고 끝낸다 |
| 쓰는 곳이 둘 이상이다 | 암시적 머신 후보 | 1단계부터 전체 절차 |
| 쓰는 곳은 한 곳이지만 출발 상태를 검사하지 않는다 | 가드 없는 전환 | 1단계부터 전체 절차 |
| 상태를 담는 필드가 없다 | 대상 아님 | 아무것도 보고하지 않는다 |

빠른 점검 보고는 한 줄이면 된다. 예: `order.status: 쓰는 곳 4곳 (orders/api.py:88 외 3곳), 전체 점검 진행`.

## 1단계: 상태를 담는 것 찾기

상태는 enum 필드에만 있지 않다. 아래를 모두 본다.

| 종류 | 예 | 숨은 상태가 생기는 방식 |
|---|---|---|
| 상태 필드 | `status`, `phase`, `state`, `stage` | 문자열 값이 코드 여러 곳에 흩어져 오타·누락이 생긴다 |
| 불리언 플래그 묶음 | `is_paid`, `is_shipped`, `done` | 플래그 n 개가 상태 2^n 개를 만든다. 이름 없는 조합을 모두 적는다 |
| nullable 시각 | `paid_at`, `finished_at`, `deleted_at` | 값이 있고 없음이 상태다 |
| 위치 | 큐 이름, 디렉터리(`inbox/`, `done/`), 테이블 | 옮기는 코드가 전환이다 |
| 파일·락 존재 | `.lock`, `.done`, pid 파일, 마커 | 만들고 지우는 코드가 전환이다. 프로세스가 죽으면 중간 상태로 남는다 |
| 메모리 안의 값 | dict, 캐시, 싱글턴의 필드 | 재시작하면 사라지거나 저장된 값과 어긋난다 |

## 2단계: 쓰는 곳 모으기

필드마다 쓰는 곳을 빠짐없이 모은다. 아래 경로가 자주 빠진다.

- 예외 처리, `finally`, 타임아웃, 재시도 핸들러
- cron, 배치, 관리 스크립트, 마이그레이션, 기본값과 역직렬화
- 다른 서비스와 웹훅, 큐 consumer
- ORM 일괄 update, raw SQL `UPDATE ... SET status`, `setattr`, dict 키 쓰기, 파일 이동

"쓰는 곳은 이것뿐이다"라고 말하기 전에 repo 전체를 검색한다. 현재 파일만 보고 말하지 않는다.

## 3단계: 전환 표와 그림

쓰는 곳마다 전환 하나를 적는다.

| 열 | 내용 |
|---|---|
| 출발 | 이 코드가 검사하는 이전 상태. 검사하지 않으면 `아무 상태` 로 적는다 |
| 도착 | 쓰는 값 |
| 조건 | 이 코드에 들어오는 조건 |
| 진입점 | 요청 핸들러, 워커, cron 처럼 호출이 시작되는 곳 |
| 원자성 | 락, 트랜잭션, 조건부 update(CAS), 없음 |
| 근거 | `file:line` |

표를 mermaid `stateDiagram-v2` 로 그린다. 의도하지 않은 전환에는 라벨을 단다.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> pending
    pending --> paid
    paid --> shipped
    shipped --> delivered
    pending --> shipped: 결제 전 배송 (의도하지 않은 전환)
```

터미널과 채팅에서는 mermaid가 그림으로 보이지 않는다. 채팅에는 전환 표를 보이고, 그림은 markdown 파일에 넣고 그 경로를 알린다.
활성 devlog 프로젝트가 있으면 그 문서에, 없으면 scratchpad 에 넣는다.

## 4단계: 이상한 전환 찾기

의도한 머신과 비교한다. 의도한 머신은 스펙, 문서, 사용자 설명에서 가져온다. 근거가 없으면 사용자에게 묻는다.

| 점검 | 찾는 것 |
|---|---|
| 가드 없는 전환 | 출발이 `아무 상태` 인 전환. 끝난 주문이 다시 `pending` 이 되는 것 같은 역전환 |
| 동시 쓰기 | 같은 행을 둘 이상의 진입점이 읽고 고치고 쓴다(read-modify-write). 원자성이 `없음` 이다 |
| 막힌 상태 | 들어가는 전환만 있고 나오는 전환이 없다. 예외 경로에서 중간 상태로 남는다 |
| 이름 없는 상태 | `is_paid=False` 이면서 `is_shipped=True` 같은 플래그 조합에 들어가는 경로 |
| 중복 전환 | 재시도, 재실행, 재시작 때 같은 전환이 두 번 일어나고, 그 부작용(결제, 메일, 파일 쓰기)도 두 번 일어난다 |
| 순서 가정 | 이벤트, 웹훅, 비동기 작업이 보낸 순서대로 도착한다고 가정한다 |

동시 쓰기를 말하기 전에 동시 호출자가 실제로 있는지 확인한다. 워커 수, 스레드, 재시도, 인스턴스 수를 근거로 든다.

## 5단계: 실제로 일어나는지 확인

코드만 보고 버그라고 단정하지 않는다. 의심 전환마다 재현 테스트, 로그 줄, DB 쿼리 결과 중 하나로 확인한다.

| 결과 | 적는 것 |
|---|---|
| 재현됨 | 테스트 이름이나 명령, 관측값(로그 줄, row 수) |
| 재현 안 됨 | 시도한 방법과 막는 장치의 `file:line` |
| 확인 못 함 | 이유와 확인할 방법 |

검증 작업에서 부른 경우에는 금지 전환마다 테스트를 하나씩 제안한다. 허용 전환 테스트, 금지 전환 거부 테스트, 동시 쓰기 테스트, 재시도 멱등성 테스트를 만든다.

## 보고

결론을 먼저 쓴다. 머신이 몇 개인지, 이상 전환이 몇 개인지, 그중 몇 개가 재현됐는지를 쓴다. 그 뒤에 머신마다 전환 표, 그림 경로, 4단계 점검 결과, 5단계 확인 결과를 둔다.
디버깅 중이면 재현된 전환을 막는 수정 방향을 제안한다. 최적화와 리팩터 중이면 변경 전과 후의 표 차이만 보고한다.
