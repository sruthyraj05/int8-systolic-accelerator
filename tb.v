
`timescale 1ns/1ps

module tb;

  // =================================
  // TEST CONFIGURATION
  // =================================
  localparam N = 200;

  reg clk = 0;
  reg rst = 1;

  reg s_valid = 0;
  reg m_ready = 0;
  reg [31:0] s_data = 0;

  wire s_ready;
  wire m_valid;
  wire [31:0] m_data;

  integer A [0:3][0:3];
  integer B [0:3][0:3];

  integer job, r, col, k;
  integer expected;
  integer errors = 0;
  integer total_outputs = 0;

  reg [31:0] word;
  reg [31:0] received;

  // =================================
  // DUT
  // =================================
  accel dut (
    .clk(clk),
    .rst(rst),
    .s_valid(s_valid),
    .s_ready(s_ready),
    .s_data(s_data),
    .m_valid(m_valid),
    .m_ready(m_ready),
    .m_data(m_data)
  );

  // =================================
  // CLOCK GENERATION
  // =================================
  always #5 clk = ~clk;

  // =================================
  // WAVEFORM
  // =================================
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb);
  end

  // =================================
  // SEND INPUT WORD
  // =================================
  task send_word(input [31:0] data);
    begin
      @(negedge clk);
      s_data = data;
      s_valid = 1;

      while (!s_ready)
        @(negedge clk);

      @(posedge clk);
      #1;

      @(negedge clk);
      s_valid = 0;
      s_data = 0;
    end
  endtask

  // =================================
  // RECEIVE OUTPUT WORD
  // =================================
  task receive_word(output [31:0] data);
    begin
      @(negedge clk);
      m_ready = 1;

      while (!m_valid)
        @(negedge clk);

      data = m_data;

      @(posedge clk);
      #1;

      m_ready = 0;
    end
  endtask

  // =================================
  // MAIN TEST
  // =================================
  initial begin

    $display("--------------------------------");
    $display("  INT8 MATRIX ACCELERATOR TEST");
    $display("--------------------------------");

    // RESET
    repeat (5) @(posedge clk);
    @(negedge clk);
    rst = 0;

    // 200 JOBS
    for (job = 0; job < N; job = job + 1) begin

      // Generate matrix A and B
      for (r = 0; r < 4; r = r + 1) begin
        for (k = 0; k < 4; k = k + 1) begin

          A[r][k] = ((job+r+k)%5)+1;
          B[r][k] = ((job+r+2*k)%5)+1;

        end
      end

      // Send 4 rows of A
      for (r = 0; r < 4; r = r + 1) begin

        word = 0;

        for (k = 0; k < 4; k = k + 1)
          word[8*k +: 8] = A[r][k];

        send_word(word);

      end

      // Send 4 columns of B
      for (col = 0; col < 4; col = col + 1) begin

        word = 0;

        for (k = 0; k < 4; k = k + 1)
          word[8*k +: 8] = B[k][col];

        send_word(word);

      end

      // Receive and verify 16 outputs
      for (r = 0; r < 4; r = r + 1) begin

        for (col = 0; col < 4; col = col + 1) begin

          expected = 0;

          for (k = 0; k < 4; k = k + 1)
            expected = expected +
                       A[r][k] * B[k][col];

          receive_word(received);

          total_outputs = total_outputs + 1;

          if (received !== expected) begin

            errors = errors + 1;

            $display(
              "FAIL Job=%0d Row=%0d Col=%0d Expected=%0d Got=%0d",
              job, r, col, expected, received
            );

          end

        end

      end

      if ((job+1)%20 == 0)
        $display("Completed %0d / %0d jobs", job+1, N);

    end

    // =================================
    // FINAL REPORT
    // =================================

    $display("--------------------------------");
    $display("       FINAL TEST REPORT");
    $display("--------------------------------");

    $display("Total Jobs     = %0d", N);
    $display("Total Outputs  = %0d", total_outputs);
    $display("Total Errors   = %0d", errors);

    if (errors == 0)
      $display("RESULT: ALL TESTS PASSED");
    else
      $display("RESULT: TEST FAILED");

    $display("--------------------------------");

    #20;
    $finish;

  end

  // Simulation timeout protection
  initial begin
    #2000000;
    $display("ERROR: Simulation timeout!");
    $finish;
  end

endmodule
