# BCH-Decoder-in-ARM-Cortex-M4-Assembly
A configurable binary **BCH (Bose–Chaudhuri–Hocquenghem) Encoder and Decoder** implemented in ARM Thumb-2 assembly language for the **ARM Cortex-M4** processor in **Keil μVision**, alongside a reference C implementation and automated C testbench.

## Supported Configurations
* **BCH (15,7,2):** 7-bit message, 8-bit parity, up to **2-bit error correction** ($g_1(x) = x^8 + x^7 + x^6 + x^4 + 1$).
* **BCH (15,5,3):** 5-bit message, 10-bit parity, up to **3-bit error correction** ($g_2(x) = x^{10} + x^8 + x^5 + x^4 + x^2 + x + 1$).

## Project Structure
* `main.s` — Top-level assembly controller (configuration setup, systematic encoding, error injection, decoder execution, and output printing).
* `bch_codec.s` — Shared RAM data buffers, generator polynomial constants (`g1`, `g2`), and utility routines (`copy_words`, `zero_words`, `print_bit_array`).
* `gf16.s` — Galois Field $\text{GF}(16)$ lookup table generation and arithmetic (`gf_init`, `gf_mul`, `gf_div`, `alpha_pow`).
* `syndrome.s` — Computes syndromes $S_1 \dots S_{2t}$ (`calculate_syndromes`).
* `bm.s` — Berlekamp–Massey solver for the Error Locator Polynomial (`berlekamp_massey`).
* `chien.s` — Chien Search root finder to locate flipped bit indices (`chien_search`).
* `print.c` — Serial I/O routines mapped to the Cortex-M4 ITM Debug (Printf) Viewer.
* `testbench.c` — Automated test harness containing 9 test vectors covering 0 to 4 injected errors across both BCH modes.
* `BCH_code.c` — Standalone reference C model (exclude from the Keil target build).

## How to Build & Run (Keil μVision)
1. Create a Keil μVision project targeting an **ARM Cortex-M4** device and add all `.s` files, `print.c`, and `testbench.c` (exclude `BCH_code.c`).
2. Under **Options for Target → C/C++ → Preprocessor Symbols**, add `AUTOMATED_TB`.
3. Ensure the startup/entry routine calls `run_all_bch_tests()`.
4. Build the target (`F7`) and start the **Simulator** (`Ctrl+F5`).
5. Open **View → Serial Windows → Debug (Printf) Viewer** (with ITM Stimulus Port 0 enabled) and press `F5` to run all 9 automated test cases.
