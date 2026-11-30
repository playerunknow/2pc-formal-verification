------------------------- MODULE IndInvIncremental -------------------------
(***************************************************************************)
(* Інкрементальна побудова індуктивного інваріанта і розширена перевірка. *)
(*                                                                         *)
(* Модель (TwoPhase.tla) тут НЕ змінюється - модуль лише додає оператори   *)
(* для перевірок у TLC і Apalache:                                         *)
(*                                                                         *)
(* 1. Ланцюжок Step0 ... Step7. Починаємо з того, що хочемо довести        *)
(*    (TypeOK /\ Consistency). TLC перебирає ВСІ стани, де кандидат        *)
(*    виконується, і робить один крок Next. Якщо кандидат порушено - це    *)
(*    контрприклад до індукції (CTI): недосяжний стан, який кандидат не    *)
(*    заборонив. Додаємо умову, що його виключає, і перевіряємо знову.     *)
(*    Порядок умов - саме той, у якому їх вимагали CTI. Step7 - перший     *)
(*    індуктивний кандидат. Apalache незалежно підтверджує кожен вердикт.  *)
(*                                                                         *)
(* 2. Абляція. IndInv з TwoPhase.tla без однієї з восьми умов: чи         *)
(*    лишається він індуктивним і чи з нього ще випливає безпека.          *)
(*                                                                         *)
(* 3. Більші N (6, 8, 10 сервісів) і перехресна перевірка індуктивності   *)
(*    в TLC (явний перебір усіх станів, де виконується інваріант).         *)
(*                                                                         *)
(* Докладно - docs/incremental_invariant.md.                               *)
(***************************************************************************)
EXTENDS TwoPhase

(***************************************************************************)
(* Вісім умов IndInv з TwoPhase.tla, кожна під власним іменем             *)
(* (нумерація - як у тексті IndInv).                                       *)
(***************************************************************************)

\* J1. Commit у мережі лише тоді, коли координатор вирішив commit
J1_CommitMsg == CommitMsg \in msgs => tmState = "committed"

\* J2. Abort у мережі лише тоді, коли координатор вирішив abort
J2_AbortMsg == AbortMsg \in msgs => tmState = "aborted"

\* J3. Голос «так» у мережі - лише від сервісу, який уже проголосував
J3_PreparedMsg == \A r \in RM : PreparedMsg(r) \in msgs => rmState[r] # "working"

\* J4. Координатор зарахував голос лише від сервісу, який уже проголосував
J4_TMPrepared == \A r \in RM : r \in tmPrepared => rmState[r] # "working"

\* J5. Хто проголосував «так», відкочується лише за рішенням координатора
J5_VotedAbort ==
    \A r \in RM : (PreparedMsg(r) \in msgs \/ r \in tmPrepared) /\ rmState[r] = "aborted"
                    => tmState = "aborted"

\* J6. Рішення commit - лише після голосів усіх сервісів
J6_CommitAllVoted == tmState = "committed" => tmPrepared = RM

\* J7. Після рішення commit жоден сервіс не працює і не відкотився
J7_CommitAllPrepared ==
    tmState = "committed" => \A r \in RM : rmState[r] \in {"prepared", "committed"}

\* J8. Сервіс фіксує транзакцію лише після рішення координатора
J8_RMCommitted == \A r \in RM : rmState[r] = "committed" => tmState = "committed"

\* Контроль: IndInv з TwoPhase.tla - це рівно TypeOK і вісім умов вище
IndInvIsConjunction ==
    IndInv <=> (TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared
                       /\ J5_VotedAbort /\ J6_CommitAllVoted /\ J7_CommitAllPrepared
                       /\ J8_RMCommitted)

(***************************************************************************)
(* 1. Ланцюжок кандидатів. Коментар перед кожним кроком - CTI, який TLC    *)
(*    знайшов для попереднього кандидата (3 сервіси, python scripts/       *)
(*    run_one.py Incr_StepK показує його по кроках).                       *)
(***************************************************************************)

\* Старт: те, що хочемо довести
Step0 == TypeOK /\ Consistency

\* CTI для Step0: усі сервіси committed, координатор committed, але в мережі
\* лежить Abort; order його отримує і відкочується - частковий коміт.
Step1 == Step0 /\ J2_AbortMsg

\* CTI для Step1: усі сервіси committed, а координатор вирішив abort (і Abort
\* у мережі); order отримує Abort - частковий коміт.
Step2 == Step1 /\ J8_RMCommitted

\* CTI для Step2: координатор committed, payment і inventory committed, а order
\* ще working і впав; після відновлення order відкочує незавершену роботу -
\* частковий коміт.
Step3 == Step2 /\ J7_CommitAllPrepared

\* CTI для Step3: координатор вирішив abort, усі відкотились, а в мережі
\* лежить Commit; order його отримує - частковий коміт.
Step4 == Step3 /\ J1_CommitMsg

\* CTI для Step4: усі сервіси відкотились, але координатор «зарахував» голоси
\* всіх і комітить - commit при відкочених сервісах (порушено J7).
Step5 == Step4 /\ J5_VotedAbort

\* CTI для Step5: у мережі голос «так» від order, а order ще working і впав;
\* після відновлення він відкочується - «так» і aborted без рішення
\* координатора (порушено J5).
Step6 == Step5 /\ J3_PreparedMsg

\* CTI для Step6: координатор зарахував голос order, а order ще working і
\* впав; після відновлення він відкочується (порушено J5).
Step7 == Step6 /\ J4_TMPrepared
\* Step7 індуктивний (TLC: 43 168 станів, з них не вийти; Apalache: NoError).
\* Умова J6 у ланцюжку не знадобилась.

\* Мінімальний інваріант: Step7 без Consistency (вона випливає з J7 і J8)
IndInvMin ==
    TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared
           /\ J5_VotedAbort /\ J7_CommitAllPrepared /\ J8_RMCommitted

(***************************************************************************)
(* 2. Абляція: IndInv без однієї умови (і без J6 та J7 разом).             *)
(***************************************************************************)
IndInvNoJ1 == TypeOK /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared /\ J5_VotedAbort
                     /\ J6_CommitAllVoted /\ J7_CommitAllPrepared /\ J8_RMCommitted
IndInvNoJ2 == TypeOK /\ J1_CommitMsg /\ J3_PreparedMsg /\ J4_TMPrepared /\ J5_VotedAbort
                     /\ J6_CommitAllVoted /\ J7_CommitAllPrepared /\ J8_RMCommitted
IndInvNoJ3 == TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J4_TMPrepared /\ J5_VotedAbort
                     /\ J6_CommitAllVoted /\ J7_CommitAllPrepared /\ J8_RMCommitted
IndInvNoJ4 == TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J5_VotedAbort
                     /\ J6_CommitAllVoted /\ J7_CommitAllPrepared /\ J8_RMCommitted
IndInvNoJ5 == TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared
                     /\ J6_CommitAllVoted /\ J7_CommitAllPrepared /\ J8_RMCommitted
IndInvNoJ6 == TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared
                     /\ J5_VotedAbort /\ J7_CommitAllPrepared /\ J8_RMCommitted
IndInvNoJ7 == TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared
                     /\ J5_VotedAbort /\ J6_CommitAllVoted /\ J8_RMCommitted
IndInvNoJ8 == TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared
                     /\ J5_VotedAbort /\ J6_CommitAllVoted /\ J7_CommitAllPrepared
IndInvNoJ6J7 == TypeOK /\ J1_CommitMsg /\ J2_AbortMsg /\ J3_PreparedMsg /\ J4_TMPrepared
                       /\ J5_VotedAbort /\ J8_RMCommitted

\* Порожній крок: TLC з NEXT Stutter лише рахує стани, що задовольняють INIT
Stutter == UNCHANGED vars

\* Усі три властивості безпеки разом (для перевірки «інваріант => безпека»)
Safety == Consistency /\ CommitValidity /\ FollowsTM

(***************************************************************************)
(* 3. Більші N для Apalache                                                *)
(***************************************************************************)
ConstInit6 ==
    /\ RM = {"payment", "inventory", "order", "delivery", "notification", "billing"}
    /\ Mutant = FALSE

ConstInit8 ==
    /\ RM = {"payment", "inventory", "order", "delivery", "notification", "billing",
             "loyalty", "analytics"}
    /\ Mutant = FALSE

ConstInit10 ==
    /\ RM = {"payment", "inventory", "order", "delivery", "notification", "billing",
             "loyalty", "analytics", "fraud", "audit"}
    /\ Mutant = FALSE

=============================================================================
