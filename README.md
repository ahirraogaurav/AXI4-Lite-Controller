# AXI4-Lite Controller Design and Verification
![Language](https://img.shields.io/badge/Language-Verilog-blue)
![Verification](https://img.shields.io/badge/Verification-SystemVerilog-purple)
![Synthesis](https://img.shields.io/badge/Synthesis-Yosys-orange)
![Checks](https://img.shields.io/badge/Checks%20Passed-72657-green)
![Coverage](https://img.shields.io/badge/Selected%20Bin%20Coverage-100%25-green)
![Status](https://img.shields.io/badge/Status-Completed-brightgreen)
A 32-bit AXI4-Lite master-slave system designed
using Verilog HDL and verified using SystemVerilog.

## Project Overview

This project implements a memory-mapped communication
system based on the AXI4-Lite protocol.

The design includes independent read and write
controllers, a register bank, five AXI communication
channels, protocol checking, randomized verification,
RTL synthesis and gate-level simulation.

## Features

- 32-bit address and data buses
- AXI4-Lite master and slave controllers
- Five independent AXI communication channels
- 16 x 32-bit register bank
- Independent AW and W handshakes
- Byte-level write control using WSTRB
- VALID/READY handshake mechanism
- Read and write response handling
- OKAY and SLVERR responses
- Response backpressure handling
- Concurrent read and write operations
- SystemVerilog protocol assertions
- Independent reference memory and scoreboard
- Randomized transaction verification
- Functional coverage counters
- Negative protocol testing
- RTL synthesis and gate-level simulation

## System Architecture

```mermaid
flowchart TD
    APP[Application Interface] <--> M[AXI4-Lite Master]

    M -->|AW: Write Address| AW[AW Channel]
    M -->|W: Write Data| W[W Channel]
    B[B Channel] -->|Write Response| M
    M -->|AR: Read Address| AR[AR Channel]
    R[R Channel] -->|Read Data and Response| M

    AW --> WC[Write Controller]
    W --> WC
    WC --> B
    WC --> REG[16 x 32-bit Register Bank]

    AR --> RC[Read Controller]
    RC --> REG
    REG --> R
    RC --> R
```

## AXI Channels

| Channel | Description |
|---------|-------------|
| AW | Write address |
| W | Write data |
| B | Write response |
| AR | Read address |
| R | Read data and response |

## Tools and Technologies

- Verilog HDL
- SystemVerilog
- Icarus Verilog
- GTKWave
- Yosys
- ABC
- VS Code
- Git and GitHub

## Project Structure

```text
AXI4-Lite-Controller/
├── rtl/
├── testbench/
├── verification/
├── simulation/
├── synthesis/
│   ├── reports/
│   └── netlist/
├── scripts/
├── docs/
│   └── screenshots/
├── README.md
└── .gitignore
```

## Verification Results

| Verification Stage | Passed Checks |
|--------------------|--------------:|
| Individual RTL modules | 223 |
| Slave integration | 172 |
| Master controller | 62 |
| Complete system | 373 |
| Directed protocol checks | 156 |
| Randomized functional checks | 10212 |
| Randomized protocol checks | 61076 |
| Negative verification tests | 10 |
| Gate-level simulation | 373 |
| Total | 72657 |

## Randomized Verification

| Seed | Functional Checks | Protocol Checks |
|------|------------------:|----------------:|
| 2027 | 2553 | 15584 |
| 1234 | 2553 | 14864 |
| 5678 | 2553 | 14768 |
| 9999 | 2553 | 15860 |

Total randomized transactions: 4064

Unexpected verification failures: 0

## Functional Coverage

| Coverage Category | Covered Bins |
|-------------------|-------------:|
| Register addresses | 16/16 |
| WSTRB combinations | 16/16 |
| AW/W arrival patterns | 3/3 |
| Write response delays | 8/8 |
| Read response delays | 8/8 |

Selected functional coverage: 100% (51/51 bins)

## Negative Verification

The protocol checker successfully detected all
11 intentional protocol violations across 10 tests.

## Synthesis Results

| Parameter | Count |
|-----------|------:|
| Total reported cells | 1656 |
| Hardware logic cells | 1646 |
| Flip-flops | 798 |
| Multiplexers | 452 |
| Other logic gates | 396 |
| Scope information cells | 10 |
| Design problems | 0 |

## Gate-Level Simulation

- Passed checks: 373
- Failed checks: 0

The synthesized netlist passed the same functional
test cases as the original RTL.

## Synthesis Instructions

Run from the project root:

```powershell
New-Item -ItemType Directory -Force synthesis/reports
New-Item -ItemType Directory -Force synthesis/netlist
yosys -l synthesis/reports/synthesis.log -s scripts/synth_axi.ys
```
## Simulation Waveforms

### 1. Register Bank Verification

![Register Bank](docs/screenshots/axi_register_bank_waveform.png)

### 2. Write Data Channel

![Write Data Channel](docs/screenshots/axi_w_channel_waveform.png)

### 3. Write Response Channel

![Write Response Channel](docs/screenshots/axi_b_channel_waveform.png)

### 4. Read Address Channel

![Read Address Channel](docs/screenshots/axi_ar_channel_waveform.png)

### 5. Read Data Channel

![Read Data Channel](docs/screenshots/axi_r_channel_waveform.png)

### 6. AXI Slave Verification

![AXI Slave](docs/screenshots/axi_slave_waveform.png)

### 7. AXI Master Verification

![AXI Master](docs/screenshots/axi_master_waveform.png)

### 8. Complete Master-Slave System

![Complete System](docs/screenshots/axi_top_waveform.png)

### 9. SystemVerilog Protocol Verification

![Protocol Verification](docs/screenshots/axi_verification_waveform.png)

### 10. Negative Protocol Verification

![Negative Verification](docs/screenshots/axi_negative_waveform.png)

### 11. Gate-Level Simulation

![Gate Level Simulation](docs/screenshots/axi_gate_waveform.png)

## Design Limitations

- Supports AXI4-Lite single-beat transactions.
- Uses a single clock domain.
- Uses an internal active-high synchronous reset.
- Protection signals are not used for access control.
- Uses manual functional coverage counters.
- Randomized transactions are sequential.
- Full AXI protocol compliance is not established.
- Verification counts include repeated assertion evaluations.
- Synthesis uses generic logic cells.
- Gate-level simulation does not include physical timing delays.

## Future Improvements

- UVM-based verification
- Formal property verification
- AXI interconnect design
- FPGA implementation
- Standard-cell technology mapping
- Static timing analysis
- Physical design and GDSII generation

## Author

Gaurav Ahirrao

Electronics and Telecommunication Engineering
Dhole Patil College of Engineering, Pune