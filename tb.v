module tb;
  localparam N=200;
  reg clk=0, rst=1, sv=0, mr=0; reg [31:0] sd=0; wire sr, mv; wire [31:0] md;
  reg signed [7:0] A[0:N-1][0:3][0:3], B[0:N-1][0:3][0:3];
  integer t,i,j,k,e, sent=0, got=0, err=0, cyc=0;
  accel dut(clk,rst,sv,sr,sd,mv,mr,md);
  always #5 clk=~clk;
  initial begin
    for (t=0;t<N;t=t+1) for (i=0;i<4;i=i+1) for (j=0;j<4;j=j+1) begin A[t][i][j]=$urandom; B[t][i][j]=$urandom; end
    repeat(2) @(negedge clk); rst=0;
    while (got<N*16 && cyc<100000) begin
      sv = (sent<N*8) && ($urandom%4!=0);
      t = sent/8; i = sent%8;
      if (sent<N*8)
        for (k=0;k<4;k=k+1) sd[8*k +: 8] = (i<4) ? A[t][i][k] : B[t][k][i-4];
      mr = $urandom%2;
      #1;
      if (sv && sr) sent=sent+1;
      if (mv && mr) begin
        t = got/16; i = (got%16)/4; j = got%4;
        e=0; for (k=0;k<4;k=k+1) e=e+A[t][i][k]*B[t][k][j];
        if (e<0) e=0;
        if (md!==e) err=err+1;
        got=got+1;
      end
      @(negedge clk); cyc=cyc+1;
    end
    $display("jobs=%0d outputs=%0d errors=%0d cycles=%0d", N, got, err, cyc); $finish;
  end
endmodule
