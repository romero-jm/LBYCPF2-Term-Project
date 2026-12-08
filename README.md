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
| `sim_1/new/tb_top.v` | Testbench | Runs 40 self-checking tests |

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

## Key signals

| Signal | From | To | Meaning |
|--------|------|----|---------|
| `entered[15:0]` | `digit_reg` | `top` | The 4 digits entered (the 1st digit is in the top 4 bits) |
| `full` | `digit_reg` | `lock_fsm` | 4 digits have been entered |
| `match` | `top` | `lock_fsm` | Entered code equals the password |
| `clr` | `lock_fsm` | `digit_reg` | Wipe the entered digits |
| `wrong` | `lock_fsm` | `attempt_counter` | Count one wrong attempt |
| `attempts[1:0]` | `attempt_counter` | `lock_fsm` | Wrong attempts so far |

## Run the demo

1. Open `lbycpf2project.xpr` in Vivado.
2. Make sure `tb_top` is the simulation top (Sources > Simulation Sources > right-click `tb_top.v` > Set as Top).
3. Click **Run Simulation > Run Behavioral Simulation**.
4. In the **Tcl Console**, type `run all`.
5. The last lines should read:
   ```
   TOTAL: 40 passed, 0 failed
   ALL TESTS PASSED
   ```

Useful waveform signals: `enter`, `digit`, `dut/entered`, `dut/u3/state`, `dut/attempts`, `unlocked`, `locked`.

## Change the password

1. In `top.v`, edit `localparam [15:0] password = 16'h4236;` (hex, one hex digit per entered digit).
2. In `tb_top.v`, edit `P1` to `P4` at the top to the same four digits.

## Limits

- The password is hardcoded, and the code is exactly 4 digits (0 to 9).
- 3 attempts, then locked until `rst`.
- No backspace, no display, and no button debouncing (inputs are clean one-cycle pulses).
