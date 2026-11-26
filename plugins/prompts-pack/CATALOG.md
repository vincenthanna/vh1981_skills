# prompts-pack 프롬프트 카탈로그

`/search-prompt` 가 읽는 색인이다. `scripts/build-catalog.py` 가 만든다. 직접 고치지 말고 스크립트를 다시 돌린다.

## Skills

`/` 명령이나 subagent 로 바로 부를 수 있다.

| 이름 | 설명 |
|---|---|
| `/prompts-pack:analyze` | 분석 전용 모드. |
| `/prompts-pack:bug-fix` | 버그 분석 -> 방향 제시 -> 승인 후 구현의 3단계로 진행한다. |
| `/prompts-pack:build_prompt` | composer를 compose-only auto 모드로 기동하는 paste-ready 시동 prompt. |
| `/prompts-pack:fsd` | <기능 이름> 인수인계 (<TICKET>): Full Self-Development(fsd): 기능 목표를 조사·계획해 격리된 git worktree + 자기완결적 handoff 문서로 만들어, 새 세션이 개발, 리뷰, 검증, PR 준비까지 끝까지 실행할 수 있게 인계한다. |
| `/prompts-pack:improve-prompt` | 프롬프트를 Claude Code에서 더 잘 동작하도록 개선한다. |
| `/prompts-pack:pr-audit` | 현재 branch의 PR 수정내용을 감사하고 검증한다. |
| `/prompts-pack:search-prompt` | 프롬프트를 자연어로 검색한다. |
| `/prompts-pack:verify` | 검증-수정 반복 사이클을 실행한다. |
| `/prompts-pack:write-report` | 분석/테스트 결과를 보고서로 정리한다. |
| agent `prompts-pack:api-documenter` | Master API documentation with OpenAPI 3.1, AI-powered tools, and modern developer experience practices. |
| agent `prompts-pack:backend-architect` | Expert backend architect specializing in scalable API design, microservices architecture, and distributed systems. |
| agent `prompts-pack:bash-pro` | Master of defensive Bash scripting for production automation, CI/CD pipelines, and system utilities. |
| agent `prompts-pack:cloud-architect` | Expert cloud architect specializing in AWS/Azure/GCP multi-cloud infrastructure design, advanced IaC (Terraform/OpenTofu/CDK), FinOps cost optimization, and … |
| agent `prompts-pack:code-reviewer` | Elite code review expert specializing in modern AI-powered code analysis, security vulnerabilities, performance optimization, and production reliability. |
| agent `prompts-pack:data-engineer` | Build scalable data pipelines, modern data warehouses, and real-time streaming architectures. |
| agent `prompts-pack:database-architect` | Expert database architect specializing in data layer design from scratch, technology selection, schema modeling, and scalable database architectures. |
| agent `prompts-pack:database-optimizer` | Expert database optimizer specializing in modern performance tuning, query optimization, and scalable architectures. |
| agent `prompts-pack:debugger` | Debugging specialist for errors, test failures, and unexpected behavior. |
| agent `prompts-pack:deployment-engineer` | Expert deployment engineer specializing in modern CI/CD pipelines, GitOps workflows, and advanced deployment automation. |
| agent `prompts-pack:docs-architect` | Creates comprehensive technical documentation from existing codebases. |
| agent `prompts-pack:error-detective` | Search logs and codebases for error patterns, stack traces, and anomalies. |
| agent `prompts-pack:fastapi-pro` | Build high-performance async APIs with FastAPI, SQLAlchemy 2.0, and Pydantic V2. |
| agent `prompts-pack:frontend-developer` | Build React components, implement responsive layouts, and handle client-side state management. |
| agent `prompts-pack:kubernetes-architect` | Expert Kubernetes architect specializing in cloud-native infrastructure, advanced GitOps workflows (ArgoCD/Flux), and enterprise container orchestration. |
| agent `prompts-pack:observability-engineer` | Build production-ready monitoring, logging, and tracing systems. |
| agent `prompts-pack:performance-engineer` | Expert performance engineer specializing in application profiling, bottleneck identification, and optimization strategies. |
| agent `prompts-pack:python-pro` | Master Python 3.12+ with modern features, async programming, performance optimization, and production-ready practices. |
| agent `prompts-pack:security-auditor` | Expert security auditor specializing in DevSecOps, comprehensive cybersecurity, and compliance frameworks. |
| agent `prompts-pack:test-automator` | Master AI-powered test automation with modern frameworks, self-healing tests, and comprehensive quality engineering. |
| agent `prompts-pack:typescript-pro` | Master TypeScript with advanced types, generics, and strict type safety. |

## Templates

복사하거나 `@` 로 붙여 쓰는 프롬프트다. 경로는 플러그인 루트(`${CLAUDE_PLUGIN_ROOT}`) 기준이다.

| 경로 | 설명 |
|---|---|
| `lib/prompt-composer-system/CLAUDE.md` | 이 디렉토리의 문서 규약(표준 머리말·§0 metadata·layer 분류)과 prompt-composer-system 프로젝트 컨텍스트 SSOT. |
| `lib/prompt-composer-system/audit-composer-system.md` | prompt-composer-system 자체를 정기 진단하는 *감사 전용* prompt. |
| `lib/prompt-composer-system/builder/context-injection-patterns.md` | User/project/environment context를 composed prompt에 안전하고 효과적으로 주입하는 방법. |
| `lib/prompt-composer-system/builder/optimized-prompt-composer.md` | rough request + prompt component library → 실행 가능한 optimized prompt를 만드는 메타 orchestrator. |
| `lib/prompt-composer-system/builder/prompt-component-router.md` | Task Spec을 받아 어떤 component를 어떤 조합으로 활성화할지 결정하는 routing logic. |
| `lib/prompt-composer-system/builder/prompt-evaluation-rubric.md` | Composed prompt(실행 전) + 실행 결과(실행 후) 양쪽을 평가하는 rubric. |
| `lib/prompt-composer-system/builder/task-spec-template.md` | rough request → 구조화된 task spec으로 변환하는 input form. |
| `lib/prompt-composer-system/component-discovery-approve.md` | collect가 ledger에 쌓은 `proposed` 후보를 사람과 batch 심사하고, 승인분만 repo 규약대로 설계·생성·통합(router/composer)·commit하는 prompt. |
| `lib/prompt-composer-system/component-discovery-collect.md` | 외부 prompt 생태계를 검색해 라이브러리 gap을 메울 component 후보를 ledger에 적재하는 발굴 prompt. |
| `lib/prompt-composer-system/component-discovery-ledger.md` | 외부 prompt 생태계 발굴의 공유 상태 파일(SSOT). |
| `lib/prompt-composer-system/components/agent-role-dictionary.md` | Multi-agent 작업(토론·리뷰·합성)에서 sub-agent에 부여할 role들의 사전. |
| `lib/prompt-composer-system/components/autonomous-optimization-loop.md` | 측정 가능한 단일 스칼라 지표를 가진 태스크를 고정 예산·단일 변수·keep-or-revert로 에이전트가 무인 반복 개선하게 만드는 워크플로우 template. |
| `lib/prompt-composer-system/components/code-review-rubric.md` | Code change(PR/patch/commit series)를 architect×review, security-researcher×evidence-checker lens로 평가하는 rubric. |
| `lib/prompt-composer-system/components/experiment-design-template.md` | ML/systems/HCI 실험을 ml-researcher×proposer + ml-researcher×devils-advocate lens로 설계·실행·분석하는 워크플로우 template. |
| `lib/prompt-composer-system/components/multi-agent-analysis-template.md` | 여러 후보/topic을 동일 기준으로 병렬 평가해 우선순위·권고를 내는 multi-agent 워크플로우 template. |
| `lib/prompt-composer-system/components/rfc-writing-template.md` | RFC/ADR/design doc 같은 팀·외부 audience 대상 설계 문서를 pedagogy-reviewer×proposer + consistency-checker lens로 작성하는 워크플로우 template. |
| `lib/prompt-composer-system/components/speckit-spec-generation.md` | `github/spec-kit`(이하 speckit) CLI와 그 agent slash command 세트를 활용해 task의 spec/plan/tasks 등 **구조화 산출물**을 생성·갱신하는 component. |
| `lib/prompt-composer-system/trigger-prompts.md` | optimized-prompt-composer 시스템을 실제로 돌리기 위한 entry prompt 모음. |
| `lib/prompt-composer-system/trigger.md` | composer를 compose-only auto 모드로 기동하는 paste-ready 시동 prompt. |

repo checkout 에만 있는 프롬프트다. 경로는 repo 루트 기준이고, 플러그인 설치본에는 없다.

| 경로 | 설명 |
|---|---|
| `prompts/autorun-learnings.md` | autorun learnings: `autorun.md` 를 실행하며 배운 점을 날짜와 함께 한 줄씩 쌓는 파일이다. |
| `prompts/autorun.md` | autorun: 한 번에 끝까지 진행하는 작업 절차: 이 문서는 작업 하나를 받아 조사, 실행, 검증, 보고까지 중간 확인 없이 진행하는 절차다. |
| `prompts/baseline.md` | Baseline: 여러 repo에서 작업할 때 공통으로 적용하고 싶은 규칙과, 자주 쓰는 prompt들의 위치/기능을 모아둔 인덱스 문서. |
| `prompts/code_visualization.md` | C++ / GStreamer 애플리케이션 구조 시각화: 당신은 이 코드베이스를 처음 본 엔지니어에게 30분 안에 전체 구조를 이해시켜야 한다. |
| `prompts/commit_rules.md` | commit 준비 혹은 commit 만들어라 등의 명령이 올 때 다음의 rule을 지킨다 |
| `prompts/deepingsource/tests/runtime_pr_validation.md` | 아래 과정을 통해 이번 PR의 동작을 검증한다. |
| `prompts/multi-llm-debate-orchestration.md` | `multi-agent-analysis-template.md` 문서를 Claude Code(admin) + Codex + Gemini가 다층 토론을 거쳐 개선하기 위한 실행 prompt와 sub-agent 정의. |
| `prompts/translate_to_kr.md` | Claude Skill 영→한 번역 프롬프트: 아래 ▼▼▼ 부터 ▲▲▲ 까지를 통째로 복사하여 Claude(또는 Claude Code)에 붙여넣고, 마지막 `[원본]` 자리에 번역할 텍스트를 넣어 사용하세요. |

## Archive

참고용 원본 자료다. repo checkout 의 `prompts/ai-reference/` 에만 있다.

| 경로 | 설명 |
|---|---|
| `prompts/ai-reference/01_SDK/README.md` | 🛠️ SDK — 언어별 공식 클라이언트: Anthropic API를 각 언어에서 사용하기 위한 공식 SDK |
| `prompts/ai-reference/01_SDK/anthropic-sdk-csharp.md` | Anthropic C# API 라이브러리 |
| `prompts/ai-reference/01_SDK/anthropic-sdk-go.md` | Anthropic Go API 라이브러리 |
| `prompts/ai-reference/01_SDK/anthropic-sdk-java.md` | Java용 Claude SDK |
| `prompts/ai-reference/01_SDK/anthropic-sdk-php.md` | PHP용 Claude SDK |
| `prompts/ai-reference/01_SDK/anthropic-sdk-python.md` | Python용 Claude SDK |
| `prompts/ai-reference/01_SDK/anthropic-sdk-ruby.md` | Automatically handles tool execution loop: Anthropic Ruby API 라이브러리 |
| `prompts/ai-reference/01_SDK/anthropic-sdk-typescript.md` | Claude SDK for TypeScript |
| `prompts/ai-reference/01_SDK/anthropic-tokenizer-typescript.md` | or: Anthropic TypeScript Tokenizer |
| `prompts/ai-reference/02_Product/README.md` | 🤖 Product — 핵심 제품: Claude Code, Agent SDK 등 Anthropic의 주요 제품 저장소 |
| `prompts/ai-reference/02_Product/claude-agent-sdk-python.md` | Simple query: Claude Agent SDK for Python |
| `prompts/ai-reference/02_Product/claude-agent-sdk-typescript.md` | Claude Agent SDK (TypeScript) |
| `prompts/ai-reference/02_Product/claude-code.md` | Claude Code |
| `prompts/ai-reference/03_Tutorial/README.md` | 📚 Tutorial — 학습 자료: 예제 코드, 쿡북, 강좌 등 개발자 온보딩 자료 |
| `prompts/ai-reference/03_Tutorial/agent-sdk-workshop.md` | 1. Clone and enter: Agent SDK Workshop |
| `prompts/ai-reference/03_Tutorial/claude-agent-sdk-demos.md` | Claude Agent SDK Demos |
| `prompts/ai-reference/03_Tutorial/claude-cookbooks.md` | Claude Cookbooks |
| `prompts/ai-reference/03_Tutorial/claude-quickstarts.md` | Claude Quickstarts |
| `prompts/ai-reference/03_Tutorial/courses.md` | Anthropic Courses |
| `prompts/ai-reference/03_Tutorial/original-performance-takehome.md` | Anthropic's Original Performance Take-Home |
| `prompts/ai-reference/03_Tutorial/prompt-eng-interactive-tutorial.md` | Welcome to Anthropic's Prompt Engineering Interactive Tutorial |
| `prompts/ai-reference/03_Tutorial/riv2025-long-horizon-coding-agent-demo.md` | Long-Horizon Coding Agent Demo |
| `prompts/ai-reference/04_Research/README.md` | 🔬 Research — 연구 & 평가: Anthropic 연구팀의 논문 코드 및 모델 평가(Eval) 프레임워크 |
| `prompts/ai-reference/04_Research/claudes-c-compiler.md` | Compile and run: CCC — Claude's C Compiler |
| `prompts/ai-reference/04_Research/evals.md` | 모델이 작성한 평가 데이터셋 |
| `prompts/ai-reference/04_Research/hh-rlhf.md` | 개요 |
| `prompts/ai-reference/04_Research/political-neutrality-eval.md` | Political Even-handedness Evaluation |
| `prompts/ai-reference/04_Research/rogue-deploy-eval.md` | Rogue Deploy Eval |
| `prompts/ai-reference/04_Research/sleeper-agents-paper.md` | Sleeper Agents: Training Deceptive LLMs that Persist Through Safety Training"의 Samples, Prompts, Data |
| `prompts/ai-reference/04_Research/sycophancy-to-subterfuge-paper.md` | Sycophancy to Subterfuge: Investigating Reward-Tampering in Large Language Models" 리포지토리 |
| `prompts/ai-reference/04_Research/toy-models-of-superposition.md` | Toy Models of Superposition |
| `prompts/ai-reference/05_Integration/README.md` | 🔌 Integration — 통합 & 인프라: GitHub Actions, MCP 서버, DevContainer 등 외부 시스템 연동 |
| `prompts/ai-reference/05_Integration/anthropic-retrieval-demo.md` | get the search results that can be use to answer a query:: Claude Search and Retrieval Demo [Experimental] |
| `prompts/ai-reference/05_Integration/claude-ai-mcp.md` | Claude.ai MCP 통합 |
| `prompts/ai-reference/05_Integration/claude-code-action.md` | Claude Code Action |
| `prompts/ai-reference/05_Integration/claude-code-base-action.md` | Using a direct prompt: ⚠️ 이것은 Mirror Repository이다 |
| `prompts/ai-reference/05_Integration/devcontainer-features.md` | Test the feature: Dev Container Features |
| `prompts/ai-reference/05_Integration/github-mcp-server.md` | GitHub MCP Server |
| `prompts/ai-reference/06_Extension/README.md` | 🧩 Extension — 플러그인 & 스킬 플랫폼: Claude Code 플러그인, Skills 플랫폼, 업무용 확장 모음 |
| `prompts/ai-reference/06_Extension/claude-plugins-official.md` | Claude Code Plugins Directory |
| `prompts/ai-reference/06_Extension/financial-services-plugins.md` | Add the marketplace: Claude for Financial Services Plugins |
| `prompts/ai-reference/06_Extension/knowledge-work-plugins.md` | Add the marketplace first: Knowledge Work Plugins |
| `prompts/ai-reference/06_Extension/skills.md` | My Skill Name: name: my-skill-name |
| `prompts/ai-reference/07_Agent/README.md` | 🤖 Agent — 전문가 서브에이전트: PLUSINSIGHT 프로젝트에서 사용하는 Claude Code 커스텀 서브에이전트 22개를 7개 그룹으로 정리. |
| `prompts/ai-reference/07_Agent/architecture-infrastructure.md` | 아키텍처 & 인프라: 4개의 아키텍처/인프라 전문 서브에이전트. |
| `prompts/ai-reference/07_Agent/data-database.md` | 데이터 & 데이터베이스: 3개의 데이터/데이터베이스 전문 서브에이전트. |
| `prompts/ai-reference/07_Agent/debugging-exploration.md` | 디버깅 & 탐색: 2개의 디버깅/코드 탐색 전문 서브에이전트. |
| `prompts/ai-reference/07_Agent/documentation.md` | 2개의 문서화 전문 서브에이전트. |
| `prompts/ai-reference/07_Agent/language-framework-specialists.md` | 언어 & 프레임워크 전문가: 5개의 언어/프레임워크 전문 서브에이전트. |
| `prompts/ai-reference/07_Agent/observability-performance.md` | 관측성 & 성능: 3개의 관측성/성능 전문 서브에이전트. |
| `prompts/ai-reference/07_Agent/quality-security.md` | 코드 품질 & 보안: 3개의 코드 품질/보안 전문 서브에이전트. |
| `prompts/ai-reference/08_Workflow/README.md` | 🔄 Workflow — 개발 워크플로우 스킬 & 템플릿: Claude Code 커스텀 스킬과 개발 프로세스 템플릿 모음. |
| `prompts/ai-reference/08_Workflow/commit.md` | commit: Conventional Commits 형식의 원자적(atomic) git 커밋을 자동 생성하는 Claude Code 스킬. |
| `prompts/ai-reference/08_Workflow/develop.md` | develop: 멀티 에이전트 합의(consensus) 기반 기능 개발을 오케스트레이션하는 Claude Code 스킬. |
| `prompts/ai-reference/08_Workflow/phased-development.md` | phased-development: 대규모 코드 변경을 단계별로 설계/구현/검증하는 프로세스 템플릿. |
| `prompts/ai-reference/08_Workflow/pr.md` | pr: GitHub PR 생성/업데이트를 자동화하는 Claude Code 스킬. |
| `prompts/ai-reference/08_Workflow/qa.md` | qa: RC(Release Candidate) 태그의 빌드-설치-배포를 검증하는 루프형 Claude Code 스킬. |
| `prompts/ai-reference/08_Workflow/release.md` | release: 릴리스 브랜치에서 최종 릴리스를 발행하는 Claude Code 스킬. |
| `prompts/ai-reference/08_Workflow/releasebranch.md` | releasebranch: 릴리스 및 기능 브랜치에 RC(Release Candidate) 태그를 생성하는 Claude Code 스킬. |
| `prompts/ai-reference/08_Workflow/review-claudemd.md` | review-claudemd: Claude Code 대화 히스토리를 분석하여 CLAUDE.md 파일과 `.claude/rules/`를 자동 개선하는 스킬. |
| `prompts/ai-reference/08_Workflow/testbranch.md` | testbranch: 라이브 PLUSINSIGHT 설치본에 브랜치 코드를 마운트하고 자동 검증을 실행하는 Claude Code 스킬. |
| `prompts/ai-reference/09_Vertical/README.md` | 🏥 Vertical — 산업별 솔루션: 헬스케어, 생명과학 등 업종 특화 적용 사례 |
| `prompts/ai-reference/09_Vertical/healthcare.md` | Add the marketplace: Claude Code 헬스케어 마켓플레이스 |
| `prompts/ai-reference/09_Vertical/life-sciences.md` | Add the marketplace: Life Sciences Marketplace for Claude Code |
| `prompts/ai-reference/10_Safety/README.md` | 🛡️ Safety — 안전 & 정책: Claude Constitution, 보안 리뷰, 모니터링 가이드 |
| `prompts/ai-reference/10_Safety/claude-code-monitoring-guide.md` | Claude Code ROI 측정 가이드 |
| `prompts/ai-reference/10_Safety/claude-code-security-review.md` | Run all tests: Claude Code Security Reviewer |
| `prompts/ai-reference/10_Safety/claude-constitution.md` | Claude's Constitution |
| `prompts/ai-reference/10_Safety/model-cards.md` | Model Cards — Supplementary Materials |
| `prompts/ai-reference/META.md` | META: 프로젝트 생성 지시사항 역추론: 이 디렉토리(`prompts/ai-reference/`)는 `github.com/anthropics`의 공개 저장소를 카테고리별 마크다운 문서로 정리한 **레퍼런스 문서 모음**이다. |
| `prompts/ai-reference/USAGE_GUIDE.md` | 다른 프로젝트에서 이 레퍼런스를 사용하는 방법: 이 문서는 `claude_skills_storage`를 다른 프로젝트의 Claude Code 세션에서 참조하는 방법을 설명합니다. |
