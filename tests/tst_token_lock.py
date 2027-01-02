#!/usr/bin/env python3
"""ctest tst_token_lock: tools/hxui_tokens.py resolves desktop tables from the HX-UI tokens and the platform delta,
and reports drift (a token changing under a delta key, a stale key, a lock mismatch). Usage: tst_token_lock.py"""
import copy
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import hxui_tokens as ht  # noqa: E402

tokens = json.loads(ht.TOKENS.read_text(encoding="utf-8"))
delta = json.loads(ht.DELTA.read_text(encoding="utf-8"))
fails = []


def check(cond, what):
    if not cond:
        fails.append(what)


def tables(tk, dl):
    t = ht.Tokens(tk, dl)
    return t, t.table(ht.RADIUS_KEYS), t.table(ht.MOTION_KEYS), t.table(ht.TYPE_KEYS), t.springs()


# the committed state: every delta key is read, matches its token, has a reason; the lock matches the copy
t, radius, motion, type_, springs = tables(tokens, delta)
check(ht.problems(ht.TOKENS, t) == [], f"committed tokens drift: {ht.problems(ht.TOKENS, t)}")
check(radius["radiusSm"] == 6 and motion["durFast"] == 120 and type_["fontBody"] == 14, "delta values not applied")
check(type_["fontCaption"] == 12 and type_["fontTitle"] == 20, "token type steps (micro 12, heading 20) not read")
# removing a delta key follows HX-UI
d2 = copy.deepcopy(delta)
del d2["delta"]["radius.sm"], d2["delta"]["type.size.body"]
_, r2, _, ty2, _ = tables(tokens, d2)
check(r2["radiusSm"] == tokens["radius"]["sm"] and ty2["fontBody"] == 15, "removed delta key did not follow HX-UI")
# an upstream change under a delta key is drift
tk3 = copy.deepcopy(tokens)
tk3["radius"]["md"] = 11
t3 = tables(tk3, delta)[0]
check(any("radius.md" in p for p in ht.problems(ht.TOKENS, t3)), "token change under a delta key not reported")
# upstream springs: reported while the delta reserves them; converted once the delta key goes
tk4 = copy.deepcopy(tokens)
tk4["motion"]["spring"] = {"snappy": {"response": 0.3, "dampingRatio": 0.85}, "smooth": {"settle": 400, "ratio": 1},
                           "bouncy": {"stiffness": 300, "damping": 16}, "gentle": {"response": 0.6, "dampingRatio": 1}}
t4 = tables(tk4, delta)[0]
check(sum("motion.spring." in p for p in ht.problems(ht.TOKENS, t4)) == 4,
      "upstream springs under the delta not reported")
d4 = copy.deepcopy(delta)
for k in ("snappy", "smooth", "bouncy", "gentle"):
    del d4["delta"]["motion.spring." + k]
sp = tables(tk4, d4)[4]
check(sp["springSmooth"] == {"settle": 400, "ratio": 1.0}, f"settle/ratio spring token: {sp['springSmooth']}")
check(abs(sp["springBouncy"]["ratio"] - 0.46) < 0.01 and sp["springSnappy"]["ratio"] == 0.85, f"springs: {sp}")
# a delta key nothing reads is stale
d5 = copy.deepcopy(delta)
d5["delta"]["radius.huge"] = {"token": None, "qt": 1, "reason": "x"}
t5 = tables(tokens, d5)[0]
check(any("radius.huge" in p and "stale" in p for p in ht.problems(ht.TOKENS, t5)), "stale delta key not reported")

print("\n".join(fails) if fails else "token lock / platform delta: ok")
sys.exit(1 if fails else 0)
