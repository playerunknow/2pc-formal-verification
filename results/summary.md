# Результати перевірки моделі 2PC

> Файл згенеровано скриптом `scripts/run_all.py` — не редагуйте вручну.

- Дата прогону: 2026-11-30 18:04 UTC
- TLC 2026.11.28.004411 (реліз `v1.8.0`), Apalache v0.50.3, Java 21.0.13.0.3, Python 3.13.18

## TLC — перебір усіх досяжних станів

| Конфігурація | Сервісів | Що перевіряє | Distinct states | Generated | Глибина | Час, с | Очікувано | Отримано | Збіг |
|---|---|---|---|---|---|---|---|---|---|
| Full_2 | 2 | повна модель, 2 сервіси: S1-S5, L1-L3 | 1 840 | 10 525 | 15 | 1.1 | No error | ✔ No error | ✔ |
| Full | 3 | повна модель, 3 сервіси: S1-S5, L1-L3 | 28 832 | 218 369 | 20 | 5.2 | No error | ✔ No error | ✔ |
| Full_4 | 4 | повна модель, 4 сервіси: S1-S5, L1-L3 | 477 760 | 4 524 241 | 25 | 65.0 | No error | ✔ No error | ✔ |
| NoFailures | 3 | без збоїв: усе + L4 | 163 | 626 | 11 | 0.8 | No error | ✔ No error | ✔ |
| NoTMRecovery_Safety | 3 | координатор не відновлюється: safety зберігається | 28 828 | 203 906 | 21 | 1.4 | No error | ✔ No error | ✔ |
| NoTMRecovery_Deadlock | 3 | координатор не відновлюється: очікується блокування (L1) | — | — | — | 0.6 | порушено `DeadlockFreeNoTMRecovery` | ✘ `DeadlockFreeNoTMRecovery` violated | ✔ |
| NoTMRecovery_Termination | 3 | координатор не відновлюється: очікується незавершення (L2) | — | — | — | 3.3 | порушено `Termination` | ✘ `Termination` violated | ✔ |
| Mutant | 3 | зламаний координатор: очікується частковий коміт (S2) | — | — | — | 0.6 | порушено `Consistency` | ✘ `Consistency` violated | ✔ |

Для конфігурацій із порушенням кількість станів залежить від порядку обходу воркерами TLC, тому вона не наводиться (див. сирі логи в `results/tlc/`).

## Apalache — індуктивний інваріант

| Перевірка | Сервісів | Що доводить | init | next | inv | length | Час, с | Очікувано | Отримано | Збіг |
|---|---|---|---|---|---|---|---|---|---|---|
| ConstInit_InitImpliesIndInv | 3 | Init => IndInv | Init | — | IndInv | 0 | 2.5 | NoError | NoError | ✔ |
| ConstInit_Inductive | 3 | IndInv /\ Next => IndInv' | IndInv | Next | IndInv | 1 | 3.1 | NoError | NoError | ✔ |
| ConstInit_IndInvImpliesConsistency | 3 | IndInv => Consistency | IndInv | — | Consistency | 0 | 2.6 | NoError | NoError | ✔ |
| ConstInit_IndInvImpliesCommitValidity | 3 | IndInv => CommitValidity | IndInv | — | CommitValidity | 0 | 2.7 | NoError | NoError | ✔ |
| ConstInit_IndInvImpliesFollowsTM | 3 | IndInv => FollowsTM | IndInv | — | FollowsTM | 0 | 2.7 | NoError | NoError | ✔ |
| ConstInit4_InitImpliesIndInv | 4 | Init => IndInv | Init | — | IndInv | 0 | 2.8 | NoError | NoError | ✔ |
| ConstInit4_Inductive | 4 | IndInv /\ Next => IndInv' | IndInv | Next | IndInv | 1 | 3.4 | NoError | NoError | ✔ |
| ConstInit4_IndInvImpliesConsistency | 4 | IndInv => Consistency | IndInv | — | Consistency | 0 | 2.5 | NoError | NoError | ✔ |
| ConstInit4_IndInvImpliesCommitValidity | 4 | IndInv => CommitValidity | IndInv | — | CommitValidity | 0 | 2.6 | NoError | NoError | ✔ |
| ConstInit4_IndInvImpliesFollowsTM | 4 | IndInv => FollowsTM | IndInv | — | FollowsTM | 0 | 2.7 | NoError | NoError | ✔ |
| ConstInit5_InitImpliesIndInv | 5 | Init => IndInv | Init | — | IndInv | 0 | 2.6 | NoError | NoError | ✔ |
| ConstInit5_Inductive | 5 | IndInv /\ Next => IndInv' | IndInv | Next | IndInv | 1 | 3.3 | NoError | NoError | ✔ |
| ConstInit5_IndInvImpliesConsistency | 5 | IndInv => Consistency | IndInv | — | Consistency | 0 | 2.6 | NoError | NoError | ✔ |
| ConstInit5_IndInvImpliesCommitValidity | 5 | IndInv => CommitValidity | IndInv | — | CommitValidity | 0 | 2.6 | NoError | NoError | ✔ |
| ConstInit5_IndInvImpliesFollowsTM | 5 | IndInv => FollowsTM | IndInv | — | FollowsTM | 0 | 2.7 | NoError | NoError | ✔ |
| ConstInitMutant_Inductive | 3 | мутант: IndInv НЕ індуктивний (очікувано) | IndInv | Next | IndInv | 1 | 2.9 | Error | Error | ✔ |

## Інкрементальна побудова індуктивного інваріанта (3 сервіси)

Старт — `TypeOK /\ Consistency`. На кожному кроці TLC перебирає **всі** стани, де кандидат виконується, і робить один крок `Next`. Якщо кандидат після кроку порушується, це контрприклад до індукції (CTI): недосяжний стан, який кандидат не заборонив. Наступний крок додає умову, що виключає саме цей CTI. Apalache незалежно перевіряє той самий кандидат через SMT. Модуль `spec/IndInvIncremental.tla`, пояснення — `docs/incremental_invariant.md`.

| Крок | Додано | Що означає | Станів у кандидата | TLC | Apalache | CTI, знайдений TLC | Збіг |
|---|---|---|---|---|---|---|---|
| Step0 | — | старт: TypeOK /\ Consistency (те, що хочемо довести) | 565 248 | CTI | Error | payment=committed (впав) inventory=committed (впав) order=committed \| TM=committed (впав); tmPrepared = {}; мережа = {Abort} → `RMRcvAbort("order")` → payment=committed (впав) inventory=committed (впав) order=aborted \| TM=committed (впав) | ✔ |
| Step1 | `J2_AbortMsg` | Abort у мережі ⇒ координатор вирішив abort | 376 832 | CTI | Error | payment=committed (впав) inventory=committed (впав) order=committed \| TM=aborted (впав); tmPrepared = {}; мережа = {Abort} → `RMRcvAbort("order")` → payment=committed (впав) inventory=committed (впав) order=aborted \| TM=aborted (впав) | ✔ |
| Step2 | `J8_RMCommitted` | сервіс committed ⇒ координатор вирішив commit | 260 096 | CTI | Error | payment=committed (впав) inventory=committed (впав) order=working (впав) \| TM=committed (впав); tmPrepared = {}; мережа = ∅ → `RMRecover("order")` → payment=committed (впав) inventory=committed (впав) order=aborted \| TM=committed (впав) | ✔ |
| Step3 | `J7_CommitAllPrepared` | рішення commit ⇒ усі сервіси prepared або committed | 182 272 | CTI | Error | payment=aborted (впав) inventory=aborted (впав) order=aborted \| TM=aborted (впав); tmPrepared = {}; мережа = {Commit} → `RMRcvCommit("order")` → payment=aborted (впав) inventory=aborted (впав) order=committed \| TM=aborted (впав) | ✔ |
| Step4 | `J1_CommitMsg` | Commit у мережі ⇒ координатор вирішив commit | 99 328 | CTI | Error | payment=aborted (впав) inventory=aborted (впав) order=aborted (впав) \| TM=init; tmPrepared = {"payment", "inventory", "order"}; мережа = ∅ → `TMCommit` → payment=aborted (впав) inventory=aborted (впав) order=aborted (впав) \| TM=committed | ✔ |
| Step5 | `J5_VotedAbort` | хто проголосував «так», відкочується лише за рішенням координатора | 83 344 | CTI | Error | payment=aborted (впав) inventory=aborted (впав) order=working (впав) \| TM=init (впав); tmPrepared = {}; мережа = {Prepared:order} → `RMRecover("order")` → payment=aborted (впав) inventory=aborted (впав) order=aborted \| TM=init (впав) | ✔ |
| Step6 | `J3_PreparedMsg` | голос «так» у мережі ⇒ сервіс уже проголосував | 53 872 | CTI | Error | payment=aborted (впав) inventory=aborted (впав) order=working (впав) \| TM=init (впав); tmPrepared = {"order"}; мережа = ∅ → `RMRecover("order")` → payment=aborted (впав) inventory=aborted (впав) order=aborted \| TM=init (впав) | ✔ |
| Step7 | `J4_TMPrepared` | голос зараховано ⇒ сервіс уже проголосував | 43 168 | ✔ індуктивний | NoError | — | ✔ |

Перший індуктивний кандидат `Step7` допускає 43 168 станів. `IndInv` з `TwoPhase.tla` (у ньому є ще умова J6) — 28 832, рівно стільки, скільки досяжних станів у `Full` (28 832). Досяжні стани завжди задовольняють IndInv, тож множини збігаються: IndInv описує досяжні стани точно.

## Абляція: чи потрібна кожна умова IndInv (Apalache, 3 сервіси)

| Прибрано | Індуктивний | Випливає безпека | Висновок | Збіг |
|---|---|---|---|---|
| J1 | ні (CTI) | так | потрібна для індукції | ✔ |
| J2 | ні (CTI) | так | потрібна для індукції | ✔ |
| J3 | ні (CTI) | так | потрібна для індукції | ✔ |
| J4 | ні (CTI) | так | потрібна для індукції | ✔ |
| J5 | ні (CTI) | так | потрібна для індукції | ✔ |
| J6 | так | так | надлишкова (J6 і J7 дублюють одна одну) | ✔ |
| J7 | так | так | надлишкова (J6 і J7 дублюють одна одну) | ✔ |
| J8 | так | ні | без неї інваріант не дає безпеки | ✔ |
| J6 і J7 | так | ні | обидві прибрати не можна: безпека вже не випливає | ✔ |

## Розширена перевірка IndInv

TLC: старт з **усіх** станів, де виконується `IndInv`, і повний перебір (а не лише з `Init`). Якщо `IndInv` індуктивний, з цих станів не вийти.

| Перевірка | Сервісів | Що перевіряє | Станів | Час, с | Очікувано | Отримано | Збіг |
|---|---|---|---|---|---|---|---|
| TLCInd_2 | 2 | IndInv індуктивний: старт з усіх станів IndInv, 2 серв. | 1 840 | 0.8 | No error | ✔ No error | ✔ |
| TLCInd_3 | 3 | IndInv індуктивний: старт з усіх станів IndInv, 3 серв. | 28 832 | 2.2 | No error | ✔ No error | ✔ |
| TLCInd_4 | 4 | IndInv індуктивний: старт з усіх станів IndInv, 4 серв. | 477 760 | 19.6 | No error | ✔ No error | ✔ |
| TLCInd_Mutant | 3 | мутант: IndInv НЕ індуктивний (очікується CTI) | — | 2.2 | порушено `IndInv` | ✘ `IndInv` violated | ✔ |

Apalache: мінімальний інваріант, контроль розкладу IndInv на умови і більші N.

| Перевірка | Сервісів | Що доводить | Час, с | Очікувано | Отримано | Збіг |
|---|---|---|---|---|---|---|
| IndInvIsConjunction | 3 | IndInv = TypeOK /\ J1 /\ ... /\ J8 | 3.1 | NoError | NoError | ✔ |
| IndInvMin_InitImplies | 3 | Init => IndInvMin | 3.0 | NoError | NoError | ✔ |
| IndInvMin_Inductive | 3 | IndInvMin /\ Next => IndInvMin' | 3.5 | NoError | NoError | ✔ |
| IndInvMin_Safety | 3 | IndInvMin => Safety | 2.7 | NoError | NoError | ✔ |
| ConstInit6_InitImpliesIndInv | 6 | Init => IndInv | 2.7 | NoError | NoError | ✔ |
| ConstInit6_Inductive | 6 | IndInv /\ Next => IndInv' | 3.8 | NoError | NoError | ✔ |
| ConstInit6_IndInvImpliesSafety | 6 | IndInv => Safety | 2.9 | NoError | NoError | ✔ |
| ConstInit8_InitImpliesIndInv | 8 | Init => IndInv | 2.9 | NoError | NoError | ✔ |
| ConstInit8_Inductive | 8 | IndInv /\ Next => IndInv' | 4.0 | NoError | NoError | ✔ |
| ConstInit8_IndInvImpliesSafety | 8 | IndInv => Safety | 2.8 | NoError | NoError | ✔ |
| ConstInit10_InitImpliesIndInv | 10 | Init => IndInv | 2.5 | NoError | NoError | ✔ |
| ConstInit10_Inductive | 10 | IndInv /\ Next => IndInv' | 4.2 | NoError | NoError | ✔ |
| ConstInit10_IndInvImpliesSafety | 10 | IndInv => Safety | 3.1 | NoError | NoError | ✔ |

## TLAPS — доведення для довільної кількості сервісів

| Модуль | Теорема | Для яких RM | Зобов'язань | Час, с | Очікувано | Отримано | Збіг |
|---|---|---|---|---|---|---|---|
| TwoPhaseProofs | `Spec => [](Consistency /\ CommitValidity /\ FollowsTM)` | довільна скінченна множина RM, Mutant = FALSE | 61/61 | 4.1 | Proved | Proved | ✔ |

## Підсумок

Збіглося з очікуваним: **85 з 85** перевірок.

Порушення в `NoTMRecovery_Deadlock`, `NoTMRecovery_Termination`, `Mutant` і помилка Apalache на мутанті — **очікувані**: вони показують, що властивості сформульовані не тривіально і що без відновлення координатора 2PC блокується.

Так само очікувані CTI на кроках `Step0`–`Step6` ланцюжка, на мутанті (`TLCInd_Mutant`) і помилки Apalache в абляції: вони показують, навіщо потрібна кожна умова індуктивного інваріанта.

## Діаграми контрприкладів

- `NoTMRecovery_Deadlock` → [`diagrams/generated/NoTMRecovery_Deadlock.puml`](../diagrams/generated/NoTMRecovery_Deadlock.puml)
- `NoTMRecovery_Termination` → [`diagrams/generated/NoTMRecovery_Termination.puml`](../diagrams/generated/NoTMRecovery_Termination.puml)
- `Mutant` → [`diagrams/generated/Mutant.puml`](../diagrams/generated/Mutant.puml)
