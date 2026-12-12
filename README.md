# 3 × 3 Systolic Array for Matrix Multiplication

A Verilog matrix multiplication accelerator built around a 3 × 3 array of multiply-accumulate processing elements. An FSM accepts serialized operands, schedules the computation and returns packed results. A Python/Cocotb testbench explores how the fixed-size hardware tile can be reused to multiply larger matrices.

```text
    Matrix B weights ──────►  3 × 3 compute tile
                                PE   PE   PE
    Matrix A values ──────►     PE   PE   PE  ──────► partial sums
                                PE   PE   PE
                                  ▲           │
                         FSM: load, schedule, capture and serialize
```

## Design highlights

- **Modular RTL:** processing elements are composed into three-stage columns and a three-column tile.
- **Multiply-accumulate datapath:** 8-bit inputs feed 20-bit accumulation paths; each processing element registers a weight input.
- **Wavefront scheduling:** staggered activation inputs and registered partial sums coordinate computation across the tile.
- **Byte-serial control:** the FSM buffers nine weight bytes and nine activation bytes, runs the tile, captures three rows and serializes 180 result bits into 23 bytes.
- **Hardware/software co-design:** the Cocotb driver divides two 9 × 9 matrices into 3 × 3 blocks, transposes each weight block for the hardware layout, accumulates partial results and compares against NumPy.

## Architecture

| File | Responsibility |
| --- | --- |
| [`pe.v`](pe.v) | Registered weight input and multiply-accumulate operation |
| [`column.v`](column.v) | Three processing elements with registered partial sums |
| [`tile.v`](tile.v) | Three columns and staggered activation paths |
| [`fsm.v`](fsm.v) | Operand collection, sequencing, result capture and serialization |
| [`test_fsm.py`](test_fsm.py) | Cocotb stimulus and NumPy matrix comparison |
| [`wrapper.v`](wrapper.v) | Experimental AXI-style control and streaming wrapper |
| [`Test.py`](Test.py) | Experimental serial host driver for a corresponding hardware system |

The design's `rst` input is active low. In `fsm`, an `in_valid` pulse in the idle state selects weight load (`load=1`) or activation input (`load=0`); the **following** nine valid bytes are stored. After computation, `out_valid` accompanies 23 serialized bytes. Reconstruct the 180-bit value in little-endian byte order and extract nine 20-bit fields, as shown in the testbench.

## Run the Cocotb simulation

Requirements: Python, Icarus Verilog, `make`, Cocotb and NumPy. From the repository root:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install 'cocotb==2.0.1' numpy
make
```

The existing test generates random positive 9 × 9 matrices, performs 27 tile multiplications and checks the resulting matrix against `numpy.dot`. It exercises a useful example, but it does not cover every input, protocol edge case or arithmetic overflow. The test uses randomized inputs, so results may vary between runs.

## Scope and integration notes

- The RTL operands are **unsigned** Verilog vectors. Signed two's-complement multiplication is not implemented; the original report's signed-arithmetic description should not be treated as the behavior of this RTL.
- The FSM has no input-ready signal or output backpressure. A sender must respect its state and timing, and a receiver must accept output as it is produced.
- `wrapper.v` is an experimental simplified AXI-style interface, not a complete AXI implementation: write address and data valid must coincide, responses are not held for backpressure, and stream ready is not used to stall the output.
- `Test.py` assumes a separate UART hardware interface and `COM3`; the included RTL does not implement that UART bridge. Adapt the host script and implement or supply the bridge before using it with a board.
- The [original project report](docs/Assignment_report.pdf) is included for design context. Some claims in the report, including signed arithmetic and timing/verification conclusions, are broader than the RTL and available evidence establish.

## Possible extensions

Add signed arithmetic with explicit overflow handling, ready/valid backpressure, protocol-compliant bus interfaces, deterministic corner-case tests and FPGA synthesis and timing measurements.
