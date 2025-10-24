# 8th Order IIR Low-Pass Filter - VLSI Implementation

## Project Overview
Hardware implementation of an 8th-order IIR Butterworth low-pass filter with 25 kHz cutoff frequency, featuring MATLAB simulation and Verilog RTL design with 8-bit coefficient quantization.


## Features
- **Filter Specifications**
  - 8th Order Butterworth IIR
  - 25 kHz Cutoff Frequency
  - 100 kHz Sampling Rate
  - 8-bit Coefficient Quantization

- **Hardware Features**
  - Fully pipelined architecture
  - 8-bit signed data processing
  - 32-bit internal precision
  - Direct Form I implementation
  - Saturation arithmetic

- **Verification**
  - MATLAB-to-Verilog test flow
  - Multi-frequency validation (10kHz, 40kHz)
  - VCD waveform generation
  - Stability analysis
