# Systolic Array Based INT8 Matrix Accelerator (Verilog)

4x4 matrix multiplier: input FIFO -> FSM -> systolic array -> ReLU,
with valid/ready streaming.

## Results
- 200 randomized jobs, 3,200 outputs, 0 mismatches
- 10-cycle compute phase, 34 cycles per job without stalls
- 20,036 generic cells (Yosys)
- Timing and power not measured; not tested on FPGA

## Run
```
iverilog -g2012 design.v tb.v
vvp a.out
```

## Waveform
![Simulation waveform](waveform.png)
