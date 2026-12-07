---
name: test-environment-traps
description: Use when tests or measurements on a Windows machine behave differently from CI or production. A "newest first" ordering test flakes because two rows share a timestamp, a lock or race test passes on SQLite, a Playwright run reports low or odd frame rates, or a headed browser seems to ignore the discrete GPU.
---

# Windows test-environment traps

## The trap

**The clock is coarse.** Python 3.12 on Windows reads the wall clock in steps of about 15.6 ms (`time.get_clock_info('time').resolution` gives `0.015625`; 200,000 reads produced 31 distinct values). Two quick requests in a test can get the same `created_at`, so "newest first" ordering is a coin toss: one history test failed about two runs in three. Linux production resolves microseconds, so the product is fine and the test premise is wrong.

**SQLite ignores `FOR UPDATE`.** A unit test on SQLite cannot see a row lock, so a missing lock passes. In one case an invite link was accepted twice in 5 of 5 runs on a real database.

**Browser GPU choice.** Chromium started by Playwright with a window (`--headed`) may draw with the integrated Intel GPU, not the discrete card. Without a window (headless) it draws in software, giving single-digit frame rates that say nothing about a real card.

## Do this instead

1. Fix the test, not the ordering. Patch the module's clock with a fixture that advances a fixed step per call:

```python
import datetime as real

@pytest.fixture
def fake_clock(monkeypatch):
    start = real.datetime(2026, 1, 1, tzinfo=real.timezone.utc); n = {"i": 0}
    class Clock(real.datetime):
        @classmethod
        def now(cls, tz=None):
            n["i"] += 1
            return start + real.timedelta(milliseconds=n["i"])
    monkeypatch.setattr("myapp.models.datetime", Clock)
```

   Then confirm the test still fails if you reverse the sort.
2. For locks, pin the statement and prove the race elsewhere. Listen to `do_orm_execute` and assert `state.statement._for_update_arg is not None` for the SELECTs you care about. Prove the race itself on a throwaway PostgreSQL: two threads, a `threading.Barrier`, each with its own session. Repeat many runs before and after the fix.
3. When a test depends on time zones, pin the zone (`process.env.TZ = 'Europe/Madrid'` in the test config) and run once with `TZ=UTC` to see the test fail when it should.
4. To measure the discrete GPU in Playwright, add the flag through launch options, then read the renderer string from the page:

```js
use: { launchOptions: { args: ['--force_high_performance_gpu'] } }
```

5. Treat a frame rate from this setup as a data point about that hardware only. Check whether the page caps its own frame rate in low-detail mode: a reading at the cap is the cap, not the card's limit. Compare cards only at the highest detail setting.

## How to check

Run the ordering test 20 times (`pytest --count` or a loop); it must pass every time. For the GPU, print `gl.getParameter(gl.RENDERER)` (or the page's stats overlay) and confirm the vendor.

## Memory

Windows time ticks at 15.6 ms and SQLite has no row locks: fake the clock, pin the lock statement, prove races on PostgreSQL; headed Playwright may pick the integrated GPU.
