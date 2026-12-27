// Self-checking testbench: writes through SPI, reads back over MISO.
module SPI_TB();
    reg clk = 0, rst_n = 0, ss_n = 1, mosi = 0;
    wire miso;
    reg [7:0] got;
    integer errors = 0, n;
    reg [7:0] addr, data;

    Spi_Wrapper DUT (.clk(clk), .rst(rst_n), .MOSI(mosi), .ss_n(ss_n), .MISO(miso));

    always #5 clk = ~clk;

    task send(input dir, input [9:0] word);
        integer i;
        begin
            @(negedge clk) ss_n = 0;
            @(negedge clk) mosi = dir;
            for (i = 9; i >= 0; i = i - 1) @(negedge clk) mosi = word[i];
        end
    endtask

    task stop;
        begin
            @(negedge clk) ss_n = 1;
            @(negedge clk);
        end
    endtask

    task receive(output [7:0] value);
        integer i;
        begin
            repeat (3) @(negedge clk);   // word captured, RAM read, byte loaded
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge clk);
                value[i] = miso;
            end
        end
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
        for (n = 0; n < 20; n = n + 1) begin
            addr = $random;
            data = $random;
            send(0, {2'b00, addr}); stop;   // write address
            send(0, {2'b01, data}); stop;   // write data
            send(1, {2'b10, addr}); stop;   // read address
            send(1, {2'b11, 8'h00});        // read data
            receive(got); stop;
            if (got !== data) begin
                errors = errors + 1;
                $display("FAIL addr=%h expected=%h got=%h", addr, data, got);
            end
        end
        $display("%0d read-backs checked, %0d errors", n, errors);
        $finish;
    end
endmodule
