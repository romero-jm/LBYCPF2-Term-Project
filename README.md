# LBYCPF2 Term Project: 4-Digit PIN Lock

A PIN lock in Verilog, verified by simulation in Vivado (no board needed).
Enter a 4-digit code: the correct code unlocks, and 3 wrong codes lock the system until reset.

**Password:** `4236`

## How it works

1. Put a digit (0 to 9) on `digit` while `enter` is high for one clock cycle. Do this four times.
2. The code is compared with the password.
3. **Correct:** `unlocked` goes high.
4. **Wrong:** the digits are cleared and the attempt count goes up by 1.
5. **3rd wrong:** `locked` goes high. Only `rst` gets it out.

## Files

All in `lbycpf2project.srcs/`:

| File | Type | Job |
|------|------|-----|
| `sources_1/new/digit_reg.v` | Clocked | Stores the 4 digits and raises `full` when done |
| `sources_1/new/attempt_counter.v` | Clocked | Counts wrong attempts (0 to 3) |
| `sources_1/new/lock_fsm.v` | Clocked | Controls the flow (the state machine) |
| `sources_1/new/top.v` | Combinational | Compares `entered` with the password and connects the modules |
| `sim_1/new/tb_top.v` | Testbench | Internal automated test (not needed for the demo) |

```
digit, enter ──► digit_reg ──entered──► top (match = entered == password)
                    ▲  │ full                      │ match
                clr │  ▼                           ▼
                  lock_fsm ◄─────────────────────────
                    │  ▲ attempts
              wrong │  │
                    ▼  │
              attempt_counter          lock_fsm ──► unlocked, locked
```

## State machine (`lock_fsm`)

| State | Code | Goes to |
|-------|------|---------|
| ENTRY | `000` | CHECK when `full` = 1 |
| CHECK | `001` | UNLOCKED if `match` = 1, else WRONG |
| WRONG | `010` | LOCKED if `attempts` = 2 (3rd miss), else ENTRY |
| UNLOCKED | `011` | Stays until reset |
| LOCKED | `100` | Stays until reset |

- `clr` and `wrong` are high only in WRONG (one cycle per failed attempt).
- `unlocked` is high only in UNLOCKED, and `locked` only in LOCKED.
- Each digit goes into its own slot of `entered`: the 1st digit in bits `[15:12]`, the 2nd in `[11:8]`, the 3rd in `[7:4]`, and the 4th in `[3:0]`. So 4, 2, 3, 6 gives `entered = 4236` (hex).

## Key signals

| Signal | From | To | Meaning |
|--------|------|----|---------|
| `entered[15:0]` | `digit_reg` | `top` | The digits entered so far |
| `full` | `digit_reg` | `lock_fsm` | 4 digits have been entered |
| `match` | `top` | `lock_fsm` | Entered code equals the password |
| `clr` | `lock_fsm` | `digit_reg` | Wipe the entered digits |
| `wrong` | `lock_fsm` | `attempt_counter` | Count one wrong attempt |
| `attempts[1:0]` | `attempt_counter` | `lock_fsm` | Wrong attempts so far |

## Running the demonstration by hand

You set the inputs yourself with mouse clicks in the Vivado simulator and advance the clock one cycle at a time. No typing of commands is needed.

### A. Open the simulation

1. Open `lbycpf2project.xpr` in Vivado.
2. In the Flow Navigator (left side), click **Simulation Settings**. On the **Simulation** tab, set **Simulation top module name** to `top` (not `tb_top`), then click **OK**.
3. Click **Run Simulation > Run Behavioral Simulation**. The simulator opens with a waveform window.
4. Add the signals you want to watch. In the **Scope** panel, click `top`. In the **Objects** panel, select the signals and drag them into the waveform:
   - `clk`, `rst`, `enter`, `digit`, `unlocked`, `locked`
   - `entered`, `full`, `match`, `clr`, `wrong`, `attempts`
   - To see the state, expand `top` in the Scope panel, click `u3`, and drag `state` into the waveform.
5. Right-click `entered` and `digit` in the waveform and set **Radix > Hexadecimal**. Set `state` to **Binary**.

### B. Learn the two basic moves

**Move 1: Set an input.** Right-click the signal name in the waveform, choose **Force Constant**, type the value, and click **OK**. The signal keeps that value until you force it again.

**Move 2: Advance one clock cycle.** In the simulator toolbar, find the **Run for** box (a number and a unit next to a play button). Set it to `10` and `ns` once. Every click on that play button now moves the simulation forward by exactly one clock cycle.

### C. Start the clock and reset the system

1. Right-click `clk` and choose **Force Clock**. Set **Period** to `10 ns` and leave the rest as it is (leading edge value 1, trailing edge value 0, duty cycle 50%). Click **OK**.
2. Force Constant: `rst` = `1`, `enter` = `0`, `digit` = `0`.
3. Click **Run for** twice (two clock cycles with reset held).
4. Force Constant: `rst` = `0`.
5. Click **Run for** once.

Check: `state` = `000`, `entered` = `0000`, and `full`, `unlocked`, `locked`, `attempts` are all 0.

### D. How to type a 4-digit code

Keep `enter` forced at 1 while you type the four digits, and change `digit` before each click of **Run for**. Each click is one clock cycle, and the system stores one digit per cycle.

1. Force Constant: `enter` = `1`, `digit` = first digit. Click **Run for**.
2. Force Constant: `digit` = second digit. Click **Run for**.
3. Force Constant: `digit` = third digit. Click **Run for**.
4. Force Constant: `digit` = fourth digit. Click **Run for**.
5. Force Constant: `enter` = `0` (do this right after the fourth digit, or the system will keep storing digits).
6. Click **Run for** to see what the system does with the code (the tables below say how many clicks each demo needs).

### E. Demo 1: the correct code (4-2-3-6)

After the reset in step C, type 4, 2, 3, 6 as in step D.

| After this step | `state` | `entered` | `full` | `unlocked` |
|-----------------|---------|-----------|--------|------------|
| Reset released | `000` | `0000` | 0 | 0 |
| digit 4, **Run for** | `000` | `4000` | 0 | 0 |
| digit 2, **Run for** | `000` | `4200` | 0 | 0 |
| digit 3, **Run for** | `000` | `4230` | 0 | 0 |
| digit 6, **Run for** | `000` | `4236` | 1 | 0 |
| `enter` = 0, **Run for** | `001` (CHECK) | `4236` | 1 | 0 (but `match` = 1) |
| **Run for** | `011` (UNLOCKED) | `4236` | 1 | **1** |

Why: the 4th digit makes `full` go high. One clock later the FSM sees `full` and moves to CHECK. One clock after that, it sees `match` = 1 and moves to UNLOCKED.

Now force `enter` = `1` and `digit` = `9`, and click **Run for** a few times. Nothing changes, because UNLOCKED ignores all input. Set `enter` back to `0`.

**To reset at any time:** Force Constant `rst` = `1`, click **Run for** twice, Force Constant `rst` = `0`, and click **Run for** once. Everything returns to the values in step C.

### F. Demo 2: a wrong code (4-2-3-5)

After a reset, type 4, 2, 3, 5 as in step D.

| After this step | `state` | `entered` | `match` | `clr` / `wrong` | `attempts` |
|-----------------|---------|-----------|---------|-----------------|------------|
| digit 5, **Run for** | `000` | `4235` | 0 | 0 / 0 | 0 |
| `enter` = 0, **Run for** | `001` (CHECK) | `4235` | 0 | 0 / 0 | 0 |
| **Run for** | `010` (WRONG) | `4235` | 0 | **1 / 1** | 0 |
| **Run for** | `000` (ENTRY) | `0000` | 0 | 0 / 0 | **1** |

Why: in WRONG, `clr` wipes the entered digits and `wrong` makes the counter go up by 1. Both are high for exactly one clock cycle. The system is back in ENTRY, ready for another try, with `attempts` = 1.

Now type the correct code (4, 2, 3, 6). It still unlocks, and `attempts` stays 1.

### G. Demo 3: three wrong codes lock the system

After a reset, type a wrong code (for example 1, 1, 1, 1) three times. Each time, finish with `enter` = 0 and three more **Run for** clicks (CHECK, WRONG, ENTRY). Then set `enter` = 1 again for the next code. Watch `attempts` go 1, 2, 3.

| During the 3rd wrong code | `state` | `attempts` | `locked` |
|---------------------------|---------|------------|----------|
| WRONG (3rd time) | `010` | 2 | 0 |
| next **Run for** | `100` (LOCKED) | 3 | **1** |

Why: in WRONG, `attempts` still shows the count before this miss, so a value of 2 means this is the 3rd miss and the FSM goes to LOCKED instead of ENTRY.

Now type the **correct** code (4, 2, 3, 6). Nothing happens: LOCKED ignores everything. Only a reset recovers it (see the reset steps in Demo 1).

### H. Quick reference

| I want to... | Do this |
|--------------|---------|
| Set an input | Right-click the signal > **Force Constant** > value > **OK** |
| Advance one clock | Click **Run for** (set to 10 ns) |
| Reset the system | `rst` = 1, **Run for** twice, `rst` = 0, **Run for** once |
| Start over completely | Click **Restart** in the toolbar, then redo step C |

## Automated self-test (internal)

`tb_top.v` runs 40 checks on its own. To use it, set the **Simulation top module name** back to `tb_top`, run the behavioral simulation, and click **Run All** in the toolbar. The simulator console should end with `TOTAL: 40 passed, 0 failed`.

## Change the password

1. In `top.v`, edit `localparam [15:0] password = 16'h4236;` (hex, one hex digit per entered digit).
2. In `tb_top.v`, edit `P1` to `P4` at the top to the same four digits (only needed for the automated test).

## Limits

- The password is hardcoded, and the code is exactly 4 digits (0 to 9).
- 3 attempts, then locked until `rst`.
- No backspace, no display, and no button debouncing (inputs are clean one-cycle pulses).
