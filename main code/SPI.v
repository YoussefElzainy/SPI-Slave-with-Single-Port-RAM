// SPI slave. One transaction: assert ss_n, send one direction bit
// (0 = write, 1 = read), then a 10-bit word, MSB first. A read-data
// transaction then returns 8 bits on MISO, MSB first.
module Spi_slave #(
    parameter IDLE      = 3'b000,
    parameter WRITE     = 3'b001,
    parameter CHK_CMD   = 3'b010,
    parameter READ_ADD  = 3'b011,
    parameter READ_DATA = 3'b100
) (
    input MOSI, ss_n, clk, rst, tx_valid,
    input [7:0] tx_data,
    output reg [9:0] rx_data,
    output reg rx_valid, MISO
);
    reg       has_read_addr;   // 1: next read transaction returns data
    reg [2:0] cs, ns;
    reg [3:0] rx_count;        // bits still to receive
    reg [3:0] tx_count;        // bits still to send
    reg [7:0] tx_shift;

    // Next-state logic
    always @(*) begin
        case (cs)
            IDLE:    ns = ss_n ? IDLE : CHK_CMD;
            CHK_CMD: if (ss_n)               ns = IDLE;
                     else if (!MOSI)         ns = WRITE;
                     else if (has_read_addr) ns = READ_DATA;
                     else                    ns = READ_ADD;
            WRITE, READ_ADD, READ_DATA: ns = ss_n ? IDLE : cs;
            default: ns = IDLE;
        endcase
    end

    // State register
    always @(posedge clk) begin
        if (~rst) cs <= IDLE;
        else      cs <= ns;
    end

    // Datapath and outputs
    always @(posedge clk) begin
        if (~rst) begin
            has_read_addr <= 0;
            rx_data  <= 0;
            rx_valid <= 0;
            MISO     <= 0;
            rx_count <= 0;
            tx_count <= 0;
            tx_shift <= 0;
        end else begin
            rx_valid <= 0;
            if (cs == IDLE || cs == CHK_CMD) begin
                rx_count <= 10;
                tx_count <= 0;
                MISO     <= 0;
            end else if (!ss_n) begin
                if (rx_count > 0) begin
                    rx_data[rx_count - 1] <= MOSI;
                    rx_count <= rx_count - 1;
                    if (rx_count == 1) begin
                        rx_valid <= 1;
                        if (cs == READ_ADD) has_read_addr <= 1;
                    end
                end

                if (cs == READ_DATA) begin
                    if (tx_valid) begin
                        tx_shift <= tx_data;
                        tx_count <= 8;
                        has_read_addr <= 0;
                    end else if (tx_count > 0) begin
                        MISO     <= tx_shift[7];
                        tx_shift <= {tx_shift[6:0], 1'b0};
                        tx_count <= tx_count - 1;
                    end
                end
            end
        end
    end
endmodule
