# LBYCPF2 Term Project: 4-Digit PIN Lock

A PIN lock in Verilog, verified by simulation in Vivado (no board needed).
Enter a 4-digit code: the correct code unlocks, and 3 wrong codes lock the system until reset.

**Password:** `4236`

## How it works

1. Put a digit (0 to 9) on `digit` and pulse `enter` for one clock cycle. Do this four times.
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

You drive the inputs yourself in the Vivado simulator, one clock cycle at a time, and watch the signals respond.

### A. Set up the simulation

1. Open `lbycpf2project.xpr` in Vivado.
2. In the Flow Navigator, click **Simulation Settings**. On the **Simulation** tab, set **Simulation top module name** to `top` (not `tb_top`), then click OK.
3. Click **Run Simulation > Run Behavioral Simulation**.
4. In the waveform window, add these signals (select `top` in the **Scope** panel and drag from the **Objects** panel):
   - `clk`, `rst`, `enter`, `digit`, `unlocked`, `locked`
   - `entered`, `full`, `match`, `clr`, `wrong`, `attempts`
   - `u3` > `state`
5. Right-click `entered` and `digit` and set the radix to **Hexadecimal**, and `state` to **Binary**.

### B. Start the clock and reset the system

Type these in the **Tcl Console** at the bottom of Vivado. The clock has a 10 ns period, so one `run 10ns` equals one clock cycle.

```
add_force /top/clk {0 0ns} {1 5ns} -repeat_every 10ns
add_force /top/rst 1
add_force /top/enter 0
add_force /top/digit 0
run 20ns
add_force /top/rst 0
run 10ns
```

(`add_force` keeps a signal at the value you give it until you change it again. If this clock command gives an error, right-click `clk` in the waveform, choose **Force Clock**, and set the period to 10 ns.)

Check: `state` = `000`, `entered` = `0000`, and `full`, `unlocked`, `locked`, `attempts` are all 0.

### C. Enter one digit

Each digit needs the same four commands: set the digit, pulse `enter` for one clock cycle, then release it.

```
add_force /top/digit 4
add_force /top/enter 1
run 10ns
add_force /top/enter 0
run 10ns
```

This is the digit **4**. Do the same with `digit 2`, then `digit 3`, then `digit 6`. Digits 0 to 9 are the same in hex, so you can type them as they are.

*Shortcut:* paste this once, and then type `press 4`, `press 2`, and so on.

```
proc press {d} {
  add_force /top/digit $d
  add_force /top/enter 1
  run 10ns
  add_force /top/enter 0
  run 10ns
}
```

### D. Demo 1: the correct code (4-2-3-6)

| After you do this | `state` | `entered` | `full` | `unlocked` |
|-------------------|---------|-----------|--------|------------|
| Reset released (step B) | `000` | `0000` | 0 | 0 |
| `press 4` | `000` | `4000` | 0 | 0 |
| `press 2` | `000` | `4200` | 0 | 0 |
| `press 3` | `000` | `4230` | 0 | 0 |
| `press 6` | `001` (CHECK) | `4236` | 1 | 0 (but `match` = 1) |
| `run 10ns` | `011` (UNLOCKED) | `4236` | 1 | **1** |

Why: the 4th digit makes `full` go high. One clock later the FSM sees `full` and moves to CHECK. One clock after that, it sees `match` = 1 and moves to UNLOCKED.

Now try `press 9` a few times. Nothing changes, because UNLOCKED ignores all input.

To reset: `add_force /top/rst 1`, `run 20ns`, `add_force /top/rst 0`, `run 10ns`. Everything returns to the step B values.

### E. Demo 2: a wrong code (4-2-3-5)

After a reset, do `press 4`, `press 2`, `press 3`, `press 5`.

| After you do this | `state` | `entered` | `match` | `clr` / `wrong` | `attempts` |
|-------------------|---------|-----------|---------|-----------------|------------|
| `press 5` | `001` (CHECK) | `4235` | 0 | 0 / 0 | 0 |
| `run 10ns` | `010` (WRONG) | `4235` | 0 | **1 / 1** | 0 |
| `run 10ns` | `000` (ENTRY) | `0000` | 0 | 0 / 0 | **1** |

Why: in WRONG, `clr` wipes the entered digits and `wrong` makes the counter go up by 1. Both pulse for exactly one clock cycle. The system is back in ENTRY, ready for another try, with `attempts` = 1.

Now enter the correct code (`press 4`, `2`, `3`, `6`, then `run 10ns`). It still unlocks, and `attempts` stays 1.

### F. Demo 3: three wrong codes lock the system

After a reset, enter a wrong code three times (for example `press 1`, `1`, `1`, `1`, then `run 10ns`, `run 10ns`, repeated three times). Watch `attempts` go 1, 2, 3.

| After the 3rd wrong code | `state` | `attempts` | `locked` |
|--------------------------|---------|------------|----------|
| WRONG, 3rd time (`run 10ns`) | `010` | 2 | 0 |
| next `run 10ns` | `100` (LOCKED) | 3 | **1** |

Why: in WRONG, `attempts` still shows the count before this miss, so a value of 2 means this is the 3rd miss and the FSM goes to LOCKED instead of ENTRY.

Now enter the **correct** code (4-2-3-6). Nothing happens: LOCKED ignores everything. Only a reset recovers it (same reset commands as in Demo 1).

### G. Quick reference

| I want to... | Do this |
|--------------|---------|
| Enter a digit | `press <digit>` (or the four commands in C) |
| Advance one clock | `run 10ns` |
| Reset the system | `add_force /top/rst 1`, `run 20ns`, `add_force /top/rst 0`, `run 10ns` |
| Restart the whole simulation | `restart` in the Tcl Console, then redo step B |

## Automated self-test (internal)

`tb_top.v` runs 40 checks on its own. To use it, set the **Simulation top module name** back to `tb_top`, run the behavioral simulation, and type `run all` in the Tcl Console. The last lines should read `TOTAL: 40 passed, 0 failed` and `ALL TESTS PASSED`.

## Change the password

1. In `top.v`, edit `localparam [15:0] password = 16'h4236;` (hex, one hex digit per entered digit).
2. In `tb_top.v`, edit `P1` to `P4` at the top to the same four digits (only needed for the automated test).

## Limits

- The password is hardcoded, and the code is exactly 4 digits (0 to 9).
- 3 attempts, then locked until `rst`.
- No backspace, no display, and no button debouncing (inputs are clean one-cycle pulses).
