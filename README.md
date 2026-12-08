# LBYCPF2 Term Project: 4-Digit PIN Lock

A PIN-based digital lock written in Verilog and verified by simulation in Vivado. The user enters a 4-digit code one digit at a time. A correct code unlocks the system. Three wrong codes lock it until it is reset.

The design is board-agnostic: it is verified entirely in the Vivado simulator with a self-checking testbench, so no FPGA board or pin assignments are needed.

## How it works

1. Put a digit (0 to 9) on the `digit[3:0]` input and pulse `enter` high for one clock cycle. Repeat until four digits are entered.
2. After the fourth digit, the controller compares the entered code with the stored password.
3. **Correct code:** `unlocked` goes high and stays high until reset.
4. **Wrong code:** the entered digits are cleared, the attempt counter goes up by one, and the user can try again.
5. **Third wrong code:** `locked` goes high. All input is ignored until `rst` is pulsed.

The password is hardcoded as **4236** (`16'h4236` in `top.v`). After the fourth digit is entered, the result appears about three clock cycles later.

## Project structure

```
lbycpf2project.xpr                      Vivado project file (open this)
lbycpf2project.srcs/
  sources_1/new/
    top.v                               Top module (combinational comparison + wiring)
    digit_reg.v                         Digit register (clocked)
    attempt_counter.v                   Wrong-attempt counter (clocked)
    lock_fsm.v                          Control state machine (clocked)
  sim_1/new/
    tb_top.v                            Self-checking testbench
```

## Block diagram

```
                     CLK, RST (to all three clocked modules)
          ┌────────────────────┬──────────────────────┬──────────────────┐
          ▼                    │                      ▼                  ▼
  ┌───────────────┐            │              ┌───────────────┐  ┌────────────────┐
  │  digit_reg    │            │              │   lock_fsm    │  │attempt_counter │
  │  (clocked)    │            │              │   (clocked)   │  │   (clocked)    │
  └──┬─────────┬──┘            │              └──┬─────────▲──┘  └───▲────────┬───┘
     ▲         │ entered[15:0] │                 │         │         │        │
 digit[3:0]    ▼               │                 │         │         │        │
 enter    ┌─────────────────┐  │                 │         │         │        │
          │  top (combi)    │──┼──── match ──────┼─────────┘         │        │
          │ match = (entered│  │                 │                   │        │
          │   == PASSWORD)  │  │                 └─ wrong ───────────┘        │
          └─────────────────┘  │                 └─ clr ──► digit_reg         │
                               │   full: digit_reg ──► lock_fsm               │
                               │   attempts[1:0]: attempt_counter ────────────┘──► lock_fsm
                               ▼
                       outputs: unlocked, locked
```

## Modules

### `digit_reg` (clocked)
Collects the four digits and reports when all four are in.

| Port | Dir | Description |
|------|-----|-------------|
| `clk`, `rst` | in | Clock and reset |
| `clr` | in | Clear the entry (from `lock_fsm`) |
| `enter` | in | One-cycle pulse: store the current digit |
| `digit[3:0]` | in | The digit to store (0 to 9) |
| `entered[15:0]` | out | The code entered so far, one hex digit per entered digit |
| `full` | out | High once four digits are stored |

A 3-bit `count` decides which 4-bit slot receives the digit: the 1st digit goes to `entered[15:12]`, the 2nd to `[11:8]`, the 3rd to `[7:4]`, and the 4th to `[3:0]`. Entering 4, 2, 3, 6 therefore gives `entered = 16'h4236`. When the fourth digit is stored, `full` goes high and further `enter` pulses are ignored. `rst` or `clr` zeroes the code, the count, and `full`.

### `attempt_counter` (clocked)
Counts wrong codes.

| Port | Dir | Description |
|------|-----|-------------|
| `clk`, `rst` | in | Clock and reset |
| `wrong` | in | High for one cycle per failed attempt |
| `attempts[1:0]` | out | Number of wrong attempts (0 to 3) |

It increases by one each clock cycle where `wrong` is high and stops at 3. Only `rst` resets it, which is why a lockout lasts until reset.

### `lock_fsm` (clocked)
The controller. It is a finite state machine with five states.

| State | Code | Meaning | Next state |
|-------|------|---------|------------|
| ENTRY | `000` | Waiting for 4 digits | CHECK when `full` = 1 |
| CHECK | `001` | Code complete, look at `match` | UNLOCKED if `match` = 1, else WRONG |
| WRONG | `010` | Handle one failed attempt | LOCKED if `attempts` = 2 (this is the 3rd miss), else ENTRY |
| UNLOCKED | `011` | Correct code accepted | Stays until reset |
| LOCKED | `100` | Too many failures | Stays until reset |

The outputs come straight from the state:
- `clr` and `wrong` are high only in WRONG, so each is a one-cycle pulse per failed attempt.
- `unlocked` is high only in UNLOCKED.
- `locked` is high only in LOCKED.

In WRONG, `attempts` still holds the count from before this miss, so a value of 2 means this is the third failure.

### `top` (combinational)
Holds the password constant, computes `match = (entered == password)`, and connects the three modules.

| Port | Dir | Description |
|------|-----|-------------|
| `clk`, `rst` | in | Clock and reset |
| `enter` | in | One-cycle pulse to store a digit |
| `digit[3:0]` | in | Digit input |
| `unlocked` | out | High when the correct code was entered |
| `locked` | out | High after three wrong codes |

## Running the demonstration

**Requirements:** Xilinx Vivado with the built-in simulator (xsim). The project was created in Vivado 2026.1.

1. Clone or download this repository and open `lbycpf2project.xpr` in Vivado.
2. In the **Sources** panel, expand **Simulation Sources > sim_1** and confirm `tb_top` is the simulation top module. If it isn't, right-click `tb_top.v` and choose **Set as Top**.
3. Click **Run Simulation > Run Behavioral Simulation** in the Flow Navigator.
4. When the waveform opens, type `run all` in the **Tcl Console** at the bottom (Vivado's default run time is only 1000 ns, and the full test takes about 6 µs).
5. Read the Tcl Console. Each test prints `PASS` or `FAIL`, and the last lines should read:
   ```
   TOTAL: 40 passed, 0 failed
   ALL TESTS PASSED
   ```

### Reading the waveform
Add these signals to the waveform to follow the system (right-click a signal and choose Radix > Hexadecimal for the multi-bit ones):

| Signal | What to look for |
|--------|------------------|
| `enter`, `digit` | One-cycle pulses carrying each digit |
| `dut/entered` | Fills in one digit at a time, ending at `4236` for the correct code |
| `dut/full` | Goes high after the 4th digit |
| `dut/u3/state` | Moves ENTRY, CHECK, then UNLOCKED or WRONG |
| `dut/clr`, `dut/wrong` | One-cycle pulses after each wrong code |
| `dut/attempts` | Goes 0, 1, 2, 3 across wrong codes |
| `unlocked`, `locked` | The final results |

To zoom into a single entry, set the waveform range to about 0 to 200 ns. The first correct entry (test T2) is there.

## What the testbench checks

`tb_top.v` drives the design with a 10 ns clock and checks `unlocked`, `locked`, the attempt count, and the number of `wrong` pulses after each scenario. There are 19 scenarios and 40 checks in total.

| Test | Scenario |
|------|----------|
| T1 | Everything is off after reset |
| T2 | Correct code unlocks |
| T3 | UNLOCKED ignores further input |
| T4 | Reset from UNLOCKED, then unlock again |
| T5 | One wrong code, then correct |
| T6 | Two wrong codes, then correct on the third try |
| T7 | Three wrong codes lock the system |
| T8 | LOCKED ignores the correct code and further wrong codes |
| T9 | Reset recovers from LOCKED |
| T10 | A partial entry does nothing until four digits are in |
| T11 | Reset in the middle of an entry clears the partial code |
| T12 | A wrong digit in each of the four positions is rejected |
| T13 | Right digits in the wrong order |
| T14 | Special values: 0000, 9999, 1111 |
| T15 | Reset clears the attempt counter |
| T16 | Digit changes without `enter` are ignored |
| T17 | Back-to-back enter pulses with no idle clock |
| T18 | Extra digits after the fourth are ignored |
| T19 | Three different wrong codes lock, then recovery |

The testbench also checks that `wrong` pulses exactly once per failed attempt.

## Changing the password

1. In `top.v`, change `localparam [15:0] password = 16'h4236;`. Each hex digit is one entered digit, and it must be written in hex (`16'h`), not decimal.
2. In `tb_top.v`, change `P1`, `P2`, `P3`, and `P4` at the top of the file to the same four digits.

## Design constraints

- The password is hardcoded, with no change-password feature.
- The code is exactly four digits, each 0 to 9. The 4-bit input could carry values 10 to 15, but these are not rejected.
- A maximum of three attempts is allowed, then the lock stays locked until `rst`.
- There is no backspace or single-digit clear.
- Inputs are assumed to be clean, one-cycle `enter` pulses (no button debouncing), since the project is simulation only.
- Outputs are signals only (`unlocked`, `locked`), with no display.
