# AXI4-Lite Controller Design and Verification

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

## Architecture

Application Interface
        |
    AXI Master
        |
  AXI4-Lite Channels
        |
    AXI Slave
        |
  16 x 32-bit Register Bank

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