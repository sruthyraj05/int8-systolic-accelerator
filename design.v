
`timescale 1ns/1ps

// =====================================
// ACCELERATOR
// =====================================
module accel(
  input clk, rst,
  input s_valid, output s_ready, input [31:0] s_data,
  output m_valid, input m_ready, output [31:0] m_data
);

  localparam LOAD=2'd0, RUN=2'd1, OUT=2'd2;

  reg [1:0] state;
  reg [3:0] cnt;

  reg [31:0] A [0:3], B [0:3];
  reg [31:0] al, bt;
  reg arr_rst;

  wire f_valid;
  wire [31:0] f_data;
  wire [511:0] c;

  wire f_ready = (state==LOAD);

  fifo u_fifo(
    clk, rst, s_valid, s_ready, s_data,
    f_valid, f_ready, f_data
  );

  systolic4 u_arr(clk, arr_rst, al, bt, c);

  integer i, k;

  always @* begin
    al = 0;
    bt = 0;
    k = 0;

    for (i=0; i<4; i=i+1) begin
      k = cnt-i;

      if (state==RUN && k>=0 && k<4) begin
        al[8*i +: 8] = A[i][8*k +: 8];
        bt[8*i +: 8] = B[i][8*k +: 8];
      end
    end

    arr_rst = rst || (state==LOAD);
  end

  always @(posedge clk) begin
    if (rst) begin
      state <= LOAD;
      cnt <= 0;
    end
    else begin
      case (state)

        LOAD: if (f_valid) begin
          if (!cnt[2])
            A[cnt[1:0]] <= f_data;
          else
            B[cnt[1:0]] <= f_data;

          if (cnt==7) begin
            state <= RUN;
            cnt <= 0;
          end
          else
            cnt <= cnt+1;
        end

        RUN: begin
          if (cnt==9) begin
            state <= OUT;
            cnt <= 0;
          end
          else
            cnt <= cnt+1;
        end

        OUT: if (m_ready) begin
          if (cnt==15) begin
            state <= LOAD;
            cnt <= 0;
          end
          else
            cnt <= cnt+1;
        end

        default: state <= LOAD;

      endcase
    end
  end

  wire [31:0] word = c[32*cnt +: 32];

  assign m_valid = (state==OUT);
  assign m_data = word[31] ? 32'd0 : word;

endmodule


// =====================================
// FIFO
// =====================================
module fifo #(parameter W=32, AW=4)(
  input clk, rst,
  input s_valid, output s_ready, input [W-1:0] s_data,
  output m_valid, input m_ready, output [W-1:0] m_data
);

  reg [W-1:0] mem [0:(1<<AW)-1];

  reg [AW:0] wp, rp;

  wire full =
    (wp[AW]!=rp[AW]) &&
    (wp[AW-1:0]==rp[AW-1:0]);

  assign s_ready = !full;
  assign m_valid = (wp != rp);
  assign m_data = mem[rp[AW-1:0]];

  always @(posedge clk) begin
    if (rst) begin
      wp <= 0;
      rp <= 0;
    end
    else begin
      if (s_valid && s_ready) begin
        mem[wp[AW-1:0]] <= s_data;
        wp <= wp+1;
      end

      if (m_valid && m_ready)
        rp <= rp+1;
    end
  end

endmodule


// =====================================
// PROCESSING ELEMENT
// =====================================
module pe(
  input clk, rst,
  input signed [7:0] a_in, b_in,
  output reg signed [7:0] a_out, b_out,
  output reg signed [31:0] sum
);

  wire signed [15:0] prod = a_in * b_in;

  always @(posedge clk) begin
    if (rst) begin
      a_out <= 0;
      b_out <= 0;
      sum <= 0;
    end
    else begin
      a_out <= a_in;
      b_out <= b_in;
      sum <= sum+prod;
    end
  end

endmodule


// =====================================
// 4x4 SYSTOLIC ARRAY
// =====================================
module systolic4(
  input clk, rst,
  input [31:0] a_left, b_top,
  output [511:0] c
);

  wire signed [7:0] ah [0:3][0:4];
  wire signed [7:0] bv [0:4][0:3];

  genvar i,j;

  generate

    for (i=0; i<4; i=i+1) begin: edges

      assign ah[i][0] = a_left[8*i +: 8];
      assign bv[0][i] = b_top[8*i +: 8];

    end

    for (i=0; i<4; i=i+1) begin: row

      for (j=0; j<4; j=j+1) begin: col

        pe u(
          clk,
          rst,
          ah[i][j],
          bv[i][j],
          ah[i][j+1],
          bv[i+1][j],
          c[32*(4*i+j) +: 32]
        );

      end

    end

  endgenerate

endmodule
