# Streaming INT8 4x4 Matrix Accelerator (Verilog)
Input FIFO (valid/ready) -> FSM controller -> 4x4 systolic array -> ReLU -> output stream.
Run: iverilog -g2012 design.v tb.v && vvp a.out
design.v = fifo.v + systolic.v + accel.v. Timing (MHz) and power are not measured.
