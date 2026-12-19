---
name: fixit
description: Use when the user invokes `/fixit` (`$fixit` in Codex), usually right after a review (`/code-review`, `/simplify`, `/security-review`, Codex `/review`, PR comments). Fix the findings that have one clear, safe fix, settle the ones with a clear and easily undone recommendation, explain the rest in simple words with a recommendation, and wait.
argument-hint: "[finding numbers or extra instructions]"
disable-model-invocation: true
---

# Fixit

Act on the findings from the latest review in this conversation. If text follows `/fixit`
(`$fixit` in Codex), use it to narrow the scope ("only 1 and 3") or as extra instructions.
If there are no findings in the conversation, say so and stop: do not run a review yourself.

The goal: the user should only spend attention on findings that really need their judgment.
Everything else is fixed, decided with a recommendation the user can undo in one step, or
dismissed, with a short trace of why.

## Sort each finding

1. **Re-check** it against the current code. Reviews produce false positives, and fixing a
   non-bug adds risk. If it is false, dismiss it with a one-line reason. If it is a real
   problem, also find what triggers it: follow the callers, inputs and configuration that
   reach it.
2. **Fix it now** if there is one obvious correct fix and it stays inside the change under
   review. A fix that changes what users see is fine when it makes the code do what the
   spec, the design, the docs or an earlier decision of the user already says. A bug that
   is older than the change also counts, when its fix is small and stays in the files that
   the change already touches.
3. **Decide it** if my recommendation is clear, the user can undo it in one step, and
   nothing in the list of step 4 applies. This is the case when:
   - the recommendation keeps what is in the code now, also a fix I made before `/fixit`;
   - the recommendation is to leave the problem, with a note where the next person will
     look (a known limit in the README, a later step in the plan), because it is
     **Not today**, already a known limit, or outside the change;
   - only one option is reasonable: each other option leaves a problem worth fixing, is
     much larger, or has a defect that I can name;
   - the spec, the design or an earlier decision of the user gives the answer;
   - it is the same fix that I just made for a related finding.
4. Otherwise it **needs the user's decision**. Always ask for:
   - a security trade-off: a change that makes a check, a guard or an isolation weaker;
   - a change to a spec, a public API, stored data, or a contract that is difficult to
     change after a release;
   - work in a different branch, repository or change, or a new requirement elsewhere;
   - two or more reasonable options, where each one gives up something the user can want;
   - a trade-off that depends on real data that nobody has measured, such as false alarms;
   - a large fix;
   - likelihood **Unknown**, or a finding that I could not confirm.

When a finding sits between "decide it" and "needs the user's decision", decide it only if
nothing in the list of step 4 applies. Nothing is committed, so an unwanted decision costs
the user one "revert D2"; a question costs a round of reading each time.

## Fix

- For a bug: write a failing test first, fix, then see it pass.
- Apply each decision the same way. Put a note in the place the project already uses for
  such notes; do not make a new file only for it.
- Run the smallest relevant checks. A fix whose checks fail is not fixed: report it as such.
- Do not commit, push, or reply to or resolve PR comments. Those stay with the user.

## Report

Use these sections, in this order, and leave out any that are empty:

1. **Fixed**: one line each, plus how it was verified.
2. **Decided for you**: numbered D1, D2, .... One line each: what I chose and instead of
   what, why, the likelihood level for a problem, and how to undo it ("revert D2").
3. **Needs your decision**: numbered, most pressing first (likelihood and impact together).
   For each one, in ASD-STE100 Simplified Technical English: what is wrong, how likely it
   is (problems only, see below), why it matters, the options (A, B, ...), my
   recommendation and why, and what happens if we leave it.
4. **Dismissed**: one line each, with the reason.
5. **Not verified**: anything I could not check.

### Likelihood

For each problem, give one level, the trigger, and the evidence for it. Measure against
normal use of the whole program, not against runs of the faulty code:

- **Always**: every normal use triggers it.
- **Common**: ordinary input or a common situation triggers it.
- **Rare**: needs an unusual input, timing or failure. Name it.
- **Not today**: nothing reaches it now, but a future change could. Name that change.
- **Unknown**: the code does not tell. Say what would (logs, data, a question to the user).

Do not invent percentages, and do not guess a level: use **Unknown**. Keep likelihood apart
from impact: a rare data loss can still be worth a fix. Rare is not a reason to dismiss a
finding, but it can be a reason to recommend leaving it.

For a security finding, rate how easily an attacker can cause the trigger, not how often it
occurs by chance. If an attacker can cause it at will, it is at least **Common**, however
odd the input. It is **Rare** only if the attack also needs something the attacker does not
control.

### After the report

Stop and wait. The user may answer briefly ("1: yes, 2: B, revert D2"). Apply those
answers the same way (test first for bugs, smallest checks, no commit) and report again,
covering only what changed.
