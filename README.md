# 4×4 Output-Stationary Systolic Array (MAC Unit)

A parameterized, synthesizable **4×4 Output-Stationary Systolic Array** for matrix multiplication implemented in **SystemVerilog**, accompanied by a **self-checking verification testbench** with a golden reference matrix model. Verified via behavioral simulation in **Xilinx Vivado 2025.2 (XSim)**—passing all 16 MAC outputs with **0 errors**—and synthesized targeting **Xilinx Artix-7 (`xc7a12ticsg325-1L`)**.

---

## Table of Contents
1. [Project Overview](#project-overview)
2. [Architecture & Dataflow](#architecture--dataflow)
3. [Verification Results](#verification-results)
4. [Synthesis Utilization & Timing Metrics](#synthesis-utilization--timing-metrics)
5. [Simulation, Schematic & Floorplan Views](#simulation-schematic--floorplan-views)
6. [Directory Structure](#directory-structure)
7. [How to Run](#how-to-run)
8. [Tools Used](#tools-used)
9. [Future Work](#future-work)

---

## Project Overview
Systolic arrays are foundational compute engines in modern AI/ML accelerators and DSP pipelines, enabling high-throughput matrix multiplication ($C = A \times B$) with minimal memory bandwidth via local neighbor-to-neighbor data reuse.

- **Modular Hierarchy:** Built from a reusable **Processing Element (`pe`)** instantiated across a 4×4 grid via SystemVerilog `generate` loops.
- **Parameterized RTL:** Configurable array dimension `N` (default `4`), operand bit-width `DATA_W` (default `8`), and accumulator width `ACC_W` (default `32`).
- **Output-Stationary Dataflow:** Activations (`A`) flow West→East, weights (`B`) flow North→South, and each PE accumulates partial products in place (`acc_out <= acc_out + (a_in * b_in)`).
- **Automated Verification:** Self-checking testbench (`tb_systolic_array_4x4.sv`) injects skewed input wavefronts and compares all 16 `c_out` results against a golden reference matrix (`C_ref`).
- **Complete Front-End Profiling:** Includes behavioral simulation waveform, elaborated RTL schematic (`16 Cells`, `579 I/O Ports`, `771 Nets`), post-synthesis resource utilization, timing summary, and target Artix-7 device floorplan.

---

## Architecture & Dataflow

### Processing Element (`pe`)
- **Inputs:** `clk`, `rst_n` (active-low asynchronous reset), `en` (accumulate/shift enable), `a_in[DATA_W-1:0]`, `b_in[DATA_W-1:0]`.
- **Outputs:** `a_out[DATA_W-1:0]` (registered pass-through to East neighbor), `b_out[DATA_W-1:0]` (registered pass-through to South neighbor), `acc_out[ACC_W-1:0]` (32-bit MAC accumulator).
- **Operation:** On each `posedge clk`, when `en` is asserted, the PE forwards `a_in` and `b_in` downstream while updating `acc_out <= acc_out + (a_in * b_in)`.

### Top-Level Array (`systolic_array_4x4`)
- Connects 16 `pe` instances (`gen_row[0..3].gen_col[0..3].u_pe`) in a 2D mesh.
- Row inputs `a_in[0:3]` enter the left boundary (`a_wire[i][0]`).
- Column inputs `b_in[0:3]` enter the top boundary (`b_wire[0][j]`).
- All 16 accumulated 32-bit outputs are exposed via `c_out[0:3][0:3]`.

---

## Verification Results

### Testbench (`tb_systolic_array_4x4.sv`)
- Generates a 100 MHz clock (`clk`, 10 ns period) and holds `rst_n` low for 3 cycles before enabling the array.
- Populates 4×4 input matrices:
  - `A[i][j] = i + j + 1` → `{{1,2,3,4}, {2,3,4,5}, {3,4,5,6}, {4,5,6,7}}`
  - `B[i][j] = (i == j) ? 2 : 1` → `{{2,1,1,1}, {1,2,1,1}, {1,1,2,1}, {1,1,1,2}}`
- Computes golden reference matrix `C_ref = A * B`.
- Streams skewed wavefronts across `a_in` and `b_in` over `3*N - 1` cycles, drains the pipeline for 2 cycles, and verifies all 16 `c_out[i][j]` elements against `C_ref[i][j]` using strict 4-state inequality (`!==`).

### Simulation Summary (Vivado XSim)
- **Simulation Finish Time:** `145.000 ns`
- **Parameters Observed:** `N = 4`, `DATA_W = 8`, `ACC_W = 32` (`0x20`)
- **Error Count (`errors[31:0]`):** `00000000` (0 mismatches across all 16 MAC outputs)

```text
==== 4x4 SYSTOLIC ARRAY VERIFICATION PASSED (0 ERRORS) ====
```

---

## Synthesis Utilization & Timing Metrics

**Target Device:** Xilinx Artix-7 (`xc7a12ticsg325-1L`) | **EDA Tool:** Xilinx Vivado 2025.2

### Post-Synthesis Resource Utilization

| Resource | Used | Available | Utilization |
| :--- | :---: | :---: | :---: |
| Slice LUTs | 1392 | 8000 | ~17% |
| Slice Registers (Flip-Flops) | 704 | 16000 | ~4% |
| Bonded IOB | 579 | 150 | >100% (note below) |
| BUFGCTRL | 1 | 32 | ~3% |

> **Note on Bonded IOBs:** Because all sixteen 32-bit outputs (`c_out[0:3][0:3]`) are exposed directly as top-level ports alongside the skewed inputs, the design requires 579 I/O pins—exceeding the 150 Bonded IOBs on the `xc7a12ticsg325-1L` package. When integrating into an FPGA or SoC, this array is typically wrapped behind an AXI4-Lite/AXI4-Stream interface or serialized readout shift register to reduce pin count.

### Post-Synthesis Timing Summary

| Metric | Setup | Hold |
| :--- | :---: | :---: |
| Worst Slack (WNS / WHS) | `inf` (unconstrained) | `inf` (unconstrained) |
| Total Negative Slack (TNS / THS) | `0.000 ns` | `0.000 ns` |
| Failing Endpoints | 0 | 0 |
| Total Endpoints | 2624 | 2624 |

> No user-specified XDC clock constraints were applied during this synthesis run.

---

## Simulation, Schematic & Floorplan Views

### Behavioral Simulation Waveform
![Behavioral Simulation Waveform](docs/waveform.png)

### Elaborated RTL Schematic (16 Cells, 579 I/O Ports, 771 Nets)
![Elaborated RTL Schematic](docs/schematic.png)

### Target Device Floorplan (`xc7a12ticsg325-1L`)
![Target Device Floorplan](docs/device_floorplan.png)

---

## Directory Structure

```text
Systolic-Array-4x4-MAC/
├── systolic_array_4x4.sv
├── tb_systolic_array_4x4.sv
├── docs/
│   ├── waveform.png
│   ├── schematic.png
│   └── device_floorplan.png
└── README.md
```

- `systolic_array_4x4.sv` — Synthesizable 4×4 Output-Stationary Systolic Array and Processing Element (`pe`) RTL in SystemVerilog.
- `tb_systolic_array_4x4.sv` — Self-checking SystemVerilog verification testbench with golden reference matrix model.
- `docs/waveform.png` — Vivado XSim behavioral simulation waveform.
- `docs/schematic.png` — Vivado elaborated RTL schematic (16 Cells, 579 I/O Ports, 771 Nets).
- `docs/device_floorplan.png` — Artix-7 target device floorplan view.
- `README.md` — Project documentation.

---

## How to Run

1. Launch **Xilinx Vivado 2025.2** and click **Create Project**.
2. Name the project `systolic_array_4x4`, choose **RTL Project**, and select target part `xc7a12ticsg325-1L` (Artix-7).
3. Add `systolic_array_4x4.sv` under **Design Sources** with file type **SystemVerilog**.
4. Add `tb_systolic_array_4x4.sv` under **Simulation Sources (`sim_1`)** with file type **SystemVerilog**.
5. In **Flow Navigator**, click **Run Simulation → Run Behavioral Simulation**.
6. Check the **Tcl Console** for:
   ```text
   ==== 4x4 SYSTOLIC ARRAY VERIFICATION PASSED (0 ERRORS) ====
   ```
7. Optionally run **RTL Analysis → Open Elaborated Design → Schematic**, **Synthesis → Run Synthesis → Open Synthesized Design → Report Utilization / Report Timing Summary**, and **Window → Device** to inspect the schematic, metrics, and floorplan.

---

## Tools Used

- **HDL / Verification Language:** SystemVerilog
- **EDA Tool:** Xilinx Vivado 2025.2 (XSim Behavioral Simulator, Elaborated RTL Analysis, Synthesis)
- **Target Device:** Xilinx Artix-7 (`xc7a12ticsg325-1L`)
- **Version Control & Documentation:** Git, GitHub, Markdown

---

## Future Work

- Wrap the array behind an **AXI4-Lite** or **AXI4-Stream** interface (or serialized readout shift register) to reduce top-level I/O pin count below the 150 Bonded IOB limit on `xc7a12ticsg325-1L`.
- Add **XDC clock constraints** (`create_clock`) to extract post-synthesis WNS, critical path delay, and maximum operating frequency ($F_{\max}$).
- Infer **DSP48E1 slices** for MAC operations and evaluate utilization/timing trade-offs versus LUT-based multipliers.
- Extend verification with constrained-random input matrices, signed/unsigned arithmetic modes, and SystemVerilog Assertions (SVA).
