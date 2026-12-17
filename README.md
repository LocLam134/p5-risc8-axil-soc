# P5 Capstone: AMBA AXI4-Lite SoC with 5-Stage Pipelined RISC8 (RTL-to-GDSII)

End-to-end digital ASIC implementation of an **8-bit 5-stage pipelined RISC System-on-Chip (SoC)** integrated with an **AMBA AXI4-Lite** crossbar interconnect, an **AXI4-Lite-to-APB bridge**, and mixed-signal/digital peripherals targeting the **SkyWater 130nm (`sky130A`)** PDK at **100 MHz**.

---

## 1. System Architecture

* **CPU Core (`risc8_pipe` + `prog_rom`):** 5-stage pipeline (`IF -> ID -> EX -> MEM -> WB`) with EX/MEM & MEM/WB data forwarding, load-use hazard stalling, branch flushing, and bus-wait pipeline freezing.
* **Bus Fabric (`axil_master`, `axil_interconnect`, `axil2apb`):**
  * 32-bit AMBA AXI4-Lite master interface with byte-lane strobe (`WSTRB`) replication.
  * 1-to-4 AXI4-Lite crossbar decoder with `SLVERR` / `DECERR` fault reporting (`bus_err`).
  * Two-phase (`SETUP -> ACCESS`) APB master bridge for low-speed peripherals.
* **Memory-Mapped Peripherals:**

| Address Range | Bus | Peripheral | Description |
| :--- | :---: | :--- | :--- |
| `0x00 – 0x0F` | AXI4-Lite | `axil_ram` | 16-byte scratchpad data RAM |
| `0x10 – 0x1F` | AXI4-Lite | `axil_adc` | 8-bit SAR ADC controller (`adc_sar`) + sequential Double-Dabble mV-to-BCD converter (`adc_to_bcd`) |
| `0x30 – 0x3F` | AXI4-Lite | `axil_timer` | 16-bit timer with prescaler, glitch-free PWM generator, and rising-edge input capture IRQ |
| `0xE0 – 0xEF` | APB | `apb_gpio` | 8-bit general-purpose output port (`gpio_out[7:0]`) |
| `0xF0 – 0xFF` | APB | `apb_uart` | Full-duplex UART (`115,200 baud` @ 100 MHz, `CLKS_PER_BIT = 868`) |

---

## 2. Verification & Architectural Benchmarks

### Functional & Protocol Verification (`make sim`, `make lec`, `make gls`)
* **Self-Checking SoC Testbench (`tb_soc.v`) + Protocol Monitors (`amba_checker.v`):**
  * Verified UART boot message (`"OK"`), SAR ADC conversions (`0.625 V -> 625mV / 0xA0`, `0.300 V -> 296mV / 0x4C`), PWM duty-cycle reconfiguration (`25% -> 50%` via `uart_rx` command `0x80`), and input capture interrupt (`timer_irq`).
  * **AXI4-Lite Check:** `56` writes, `608` reads, `0` error responses, `0` protocol errors.
  * **APB Check:** `552` transfers, `0` protocol errors.
* **Logical Equivalence Check (Yosys `equiv_induct`):** `LEC PASSED` — all sequential and combinational nodes proven equivalent between RTL and synthesized Sky130 gate-level netlist.

### Pipeline & Bus Wait-State Experiments (`make exp`)

| Experiment Variant | CPI | Bus Freeze | Branch Flush | Hazard Stall | Protocol Errors | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `none` (Baseline) | **3.10** | 2,432 | 546 | 592 | 0 | `TEST PASSED` |
| `NO_FORWARDING` | **4.03** | 1,869 | 400 | 1,909 | 0 | `TEST PASSED` |
| `APB_WAIT` (+2 cycles) | **3.60** | 2,980 | 456 | 501 | 0 | `TEST PASSED` |
| `AXI_WAIT` (+2 cycles) | **3.20** | 2,559 | 527 | 573 | 0 | `TEST PASSED` |
| `APB_WAIT + AXI_WAIT` | **3.73** | 3,102 | 437 | 483 | 0 | `TEST PASSED` |

---

## 3. Physical Design & Multi-Corner Signoff (Sky130A)

Executed via **Yosys**, **OpenSTA**, **OpenROAD / LibreLane 3.0.17**, **Magic**, and **KLayout**.

| Metric | `run_100mhz` (10 ns Target) | `run_200mhz` (5 ns Overclock) |
| :--- | :---: | :---: |
| **Setup / Hold (`tt`, 25 °C, 1.80 V)** | `+5.083 ns` / `+0.312 ns` (`PASS`) | `+0.811 ns` / `+0.310 ns` (`PASS`) |
| **Setup / Hold (`ss`, 100 °C, 1.60 V)** | `+0.670 ns` / `+0.844 ns` (`PASS`) | `-2.873 ns` / `+0.081 ns` (`FAIL`) |
| **Setup / Hold (`ff`, -40 °C, 1.95 V)** | `+5.999 ns` / `+0.107 ns` (`PASS`) | `+2.032 ns` / `+0.106 ns` (`PASS`) |
| **Routing / Magic / KLayout DRC** | `0` errors (`PASS`) | `0` errors (`PASS`) |
| **LVS / Antenna / Max Slew / Max Cap** | `0` errors (`PASS`) | `0` errors (`PASS`) |
| **Real Clock Skew (`tt` / `ss` / `ff`)** | `0.045` / `0.071` / `0.033 ns` | `0.049` / `0.079` / `0.036 ns` |
| **Die Size / Core Area** | `295.46 × 306.18 µm` (`80,417.1 µm²`) | `295.46 × 306.18 µm` (`80,417.1 µm²`) |
| **Standard Cell Instances** | `13,260` | `12,614` |
| **Total Power** | `6.41 mW` | `12.75 mW` |
| **Signoff Verdict** | **`ALL CORNERS CLEAN`** | **`NOT CLEAN`** |

Final tapeout GDSII layout: `runs/run_100mhz/final/gds/risc8_soc_top.gds`

---

## 4. Quick Start

```bash
# 1. RTL simulation & protocol checks
make sim

# 2. Open presentation waveform in GTKWave
make wave

# 3. Run all 5 architectural & bus wait-state experiments
make exp

# 4. Logic Equivalence Check (RTL vs. Sky130 netlist)
make lec

# 5. View 100 MHz multi-corner signoff summary
./scripts/signoff_summary runs/run_100mhz
```

## Author

- **Name:** Lam Duy Loc
- **Student ID:** SE190907
- **Specialization:** Semiconductor & Integrated Circuit Design, FPT University
- **GitHub:** [LocLam134](https://github.com/LocLam134)
- **Email:** loc.slh11357@gmail.com
