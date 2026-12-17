---
name: fixit
description: Use when the user invokes `/fixit` (`$fixit` in Codex), usually right after a review (`/code-review`, `/simplify`, `/security-review`, Codex `/review`, PR comments). Fix the findings that have one clear, safe fix; explain the rest in simple words with a recommendation, and wait.
argument-hint: "[finding numbers or extra instructions]"
disable-model-invocation: true
---

# Fixit

Act on the findings from the latest review in this conversation. If text follows `/fixit`
(`$fixit` in Codex), use it to narrow the scope ("only 1 and 3") or as extra instructions.
If there are no findings in the conversation, say so and stop: do not run a review yourself.

The goal: the user should only spend attention on findings that really need their judgment.
Everything else is either fixed or dismissed, with a short trace of why.

## Sort each finding

1. **Re-check** it against the current code. Reviews produce false positives, and fixing a
   non-bug adds risk. If it is false, dismiss it with a one-line reason. If it is a real
   problem, also find what triggers it: follow the callers, inputs and configuration that
   reach it.
2. **Fix it now** only if all hold: there is one obvious correct fix, it stays inside the
   change under review, and it does not change behaviour that callers or users see.
3. Otherwise it **needs the user's decision**: competing fixes, a visible behaviour, API or
   data change, a pre-existing bug, scope growth, an uncertain finding, or a large fix.

When a finding sits between buckets, ask. An unwanted edit costs the user more than a
question does.

## Fix

- For a bug: write a failing test first, fix, then see it pass.
- Run the smallest relevant checks. A fix whose checks fail is not fixed: report it as such.
- Do not commit, push, or reply to or resolve PR comments. Those stay with the user.

## Report

Use these sections, in this order, and leave out any that are empty:

1. **Fixed**: one line each, plus how it was verified.
2. **Needs your decision**: numbered, most pressing first (likelihood and impact together).
   For each one, in ASD-STE100 Simplified Technical English: what is wrong, how likely it
   is (problems only, see below), why it matters, the options (A, B, ...), my
   recommendation and why, and what happens if we leave it.
3. **Dismissed**: one line each, with the reason.
4. **Not verified**: anything I could not check.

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

Stop and wait. The user may answer briefly ("1: yes, 2: B"). Apply those answers the
same way (test first for bugs, smallest checks, no commit) and report again, covering only
what changed.
