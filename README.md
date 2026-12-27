# SPI Slave with Single-Port RAM

An SPI slave connected to a 256 x 8-bit synchronous RAM, written in Verilog HDL.

## Overview Diagram

![SPI Slave with Single-Port RAM overview diagram](docs/overview.png)

## Modules

| Module | Role |
|---|---|
| `Spi_slave` | Five-state FSM: IDLE, CHK_CMD, WRITE, READ_ADD, READ_DATA |
| `Sync_Ram` | Single-port memory that decodes the received command |
| `Spi_Wrapper` | Top level (`clk`, `rst` active low, `ss_n`, `MOSI`, `MISO`) |

## Protocol

After `ss_n` goes low, the master sends one direction bit (0 = write, 1 = read) followed by a 10-bit word, MSB first. Bits are sampled on the system clock.

| Word bits 9:8 | Operation |
|---|---|
| 00 | Set write address |
| 01 | Write data |
| 10 | Set read address |
| 11 | Read data; 8 bits are returned on `MISO` |

## Verification

The testbench performs 20 random write and read-back sequences through the serial interface and compares each byte.

```bash
iverilog -g2012 -o spi.vvp "main code/"*.v "Testbench code/SPI_TB.v"
vvp spi.vvp
```

## FPGA Report

The [project report](Project%20Report/SPI%20Slave%20Project.pdf) covers Vivado synthesis and implementation with one-hot, sequential and Gray state encoding. It describes an earlier revision of the slave; the read path has since been corrected.
