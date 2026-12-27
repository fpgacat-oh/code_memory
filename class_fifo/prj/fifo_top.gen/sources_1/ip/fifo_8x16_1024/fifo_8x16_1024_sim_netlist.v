// Copyright 1986-2020 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2020.2 (win64) Build 3064766 Wed Nov 18 09:12:45 MST 2020
// Date        : Wed Nov 25 22:02:39 2026
// Host        : MS-LLZTZTPMVRTB running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode funcsim
//               d:/class/class_fifo/prj/fifo_top.gen/sources_1/ip/fifo_8x16_1024/fifo_8x16_1024_sim_netlist.v
// Design      : fifo_8x16_1024
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xc7z010clg400-1
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CHECK_LICENSE_TYPE = "fifo_8x16_1024,fifo_generator_v13_2_5,{}" *) (* downgradeipidentifiedwarnings = "yes" *) (* x_core_info = "fifo_generator_v13_2_5,Vivado 2020.2" *) 
(* NotValidForBitStream *)
module fifo_8x16_1024
   (wr_clk,
    rd_clk,
    din,
    wr_en,
    rd_en,
    dout,
    full,
    empty);
  (* x_interface_info = "xilinx.com:signal:clock:1.0 write_clk CLK" *) (* x_interface_parameter = "XIL_INTERFACENAME write_clk, FREQ_HZ 100000000, FREQ_TOLERANCE_HZ 0, PHASE 0.000, INSERT_VIP 0" *) input wr_clk;
  (* x_interface_info = "xilinx.com:signal:clock:1.0 read_clk CLK" *) (* x_interface_parameter = "XIL_INTERFACENAME read_clk, FREQ_HZ 100000000, FREQ_TOLERANCE_HZ 0, PHASE 0.000, INSERT_VIP 0" *) input rd_clk;
  (* x_interface_info = "xilinx.com:interface:fifo_write:1.0 FIFO_WRITE WR_DATA" *) input [7:0]din;
  (* x_interface_info = "xilinx.com:interface:fifo_write:1.0 FIFO_WRITE WR_EN" *) input wr_en;
  (* x_interface_info = "xilinx.com:interface:fifo_read:1.0 FIFO_READ RD_EN" *) input rd_en;
  (* x_interface_info = "xilinx.com:interface:fifo_read:1.0 FIFO_READ RD_DATA" *) output [15:0]dout;
  (* x_interface_info = "xilinx.com:interface:fifo_write:1.0 FIFO_WRITE FULL" *) output full;
  (* x_interface_info = "xilinx.com:interface:fifo_read:1.0 FIFO_READ EMPTY" *) output empty;

  wire [7:0]din;
  wire [15:0]dout;
  wire empty;
  wire full;
  wire rd_clk;
  wire rd_en;
  wire wr_clk;
  wire wr_en;
  wire NLW_U0_almost_empty_UNCONNECTED;
  wire NLW_U0_almost_full_UNCONNECTED;
  wire NLW_U0_axi_ar_dbiterr_UNCONNECTED;
  wire NLW_U0_axi_ar_overflow_UNCONNECTED;
  wire NLW_U0_axi_ar_prog_empty_UNCONNECTED;
  wire NLW_U0_axi_ar_prog_full_UNCONNECTED;
  wire NLW_U0_axi_ar_sbiterr_UNCONNECTED;
  wire NLW_U0_axi_ar_underflow_UNCONNECTED;
  wire NLW_U0_axi_aw_dbiterr_UNCONNECTED;
  wire NLW_U0_axi_aw_overflow_UNCONNECTED;
  wire NLW_U0_axi_aw_prog_empty_UNCONNECTED;
  wire NLW_U0_axi_aw_prog_full_UNCONNECTED;
  wire NLW_U0_axi_aw_sbiterr_UNCONNECTED;
  wire NLW_U0_axi_aw_underflow_UNCONNECTED;
  wire NLW_U0_axi_b_dbiterr_UNCONNECTED;
  wire NLW_U0_axi_b_overflow_UNCONNECTED;
  wire NLW_U0_axi_b_prog_empty_UNCONNECTED;
  wire NLW_U0_axi_b_prog_full_UNCONNECTED;
  wire NLW_U0_axi_b_sbiterr_UNCONNECTED;
  wire NLW_U0_axi_b_underflow_UNCONNECTED;
  wire NLW_U0_axi_r_dbiterr_UNCONNECTED;
  wire NLW_U0_axi_r_overflow_UNCONNECTED;
  wire NLW_U0_axi_r_prog_empty_UNCONNECTED;
  wire NLW_U0_axi_r_prog_full_UNCONNECTED;
  wire NLW_U0_axi_r_sbiterr_UNCONNECTED;
  wire NLW_U0_axi_r_underflow_UNCONNECTED;
  wire NLW_U0_axi_w_dbiterr_UNCONNECTED;
  wire NLW_U0_axi_w_overflow_UNCONNECTED;
  wire NLW_U0_axi_w_prog_empty_UNCONNECTED;
  wire NLW_U0_axi_w_prog_full_UNCONNECTED;
  wire NLW_U0_axi_w_sbiterr_UNCONNECTED;
  wire NLW_U0_axi_w_underflow_UNCONNECTED;
  wire NLW_U0_axis_dbiterr_UNCONNECTED;
  wire NLW_U0_axis_overflow_UNCONNECTED;
  wire NLW_U0_axis_prog_empty_UNCONNECTED;
  wire NLW_U0_axis_prog_full_UNCONNECTED;
  wire NLW_U0_axis_sbiterr_UNCONNECTED;
  wire NLW_U0_axis_underflow_UNCONNECTED;
  wire NLW_U0_dbiterr_UNCONNECTED;
  wire NLW_U0_m_axi_arvalid_UNCONNECTED;
  wire NLW_U0_m_axi_awvalid_UNCONNECTED;
  wire NLW_U0_m_axi_bready_UNCONNECTED;
  wire NLW_U0_m_axi_rready_UNCONNECTED;
  wire NLW_U0_m_axi_wlast_UNCONNECTED;
  wire NLW_U0_m_axi_wvalid_UNCONNECTED;
  wire NLW_U0_m_axis_tlast_UNCONNECTED;
  wire NLW_U0_m_axis_tvalid_UNCONNECTED;
  wire NLW_U0_overflow_UNCONNECTED;
  wire NLW_U0_prog_empty_UNCONNECTED;
  wire NLW_U0_prog_full_UNCONNECTED;
  wire NLW_U0_rd_rst_busy_UNCONNECTED;
  wire NLW_U0_s_axi_arready_UNCONNECTED;
  wire NLW_U0_s_axi_awready_UNCONNECTED;
  wire NLW_U0_s_axi_bvalid_UNCONNECTED;
  wire NLW_U0_s_axi_rlast_UNCONNECTED;
  wire NLW_U0_s_axi_rvalid_UNCONNECTED;
  wire NLW_U0_s_axi_wready_UNCONNECTED;
  wire NLW_U0_s_axis_tready_UNCONNECTED;
  wire NLW_U0_sbiterr_UNCONNECTED;
  wire NLW_U0_underflow_UNCONNECTED;
  wire NLW_U0_valid_UNCONNECTED;
  wire NLW_U0_wr_ack_UNCONNECTED;
  wire NLW_U0_wr_rst_busy_UNCONNECTED;
  wire [4:0]NLW_U0_axi_ar_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_ar_rd_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_ar_wr_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_aw_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_aw_rd_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_aw_wr_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_b_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_b_rd_data_count_UNCONNECTED;
  wire [4:0]NLW_U0_axi_b_wr_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axi_r_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axi_r_rd_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axi_r_wr_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axi_w_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axi_w_rd_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axi_w_wr_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axis_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axis_rd_data_count_UNCONNECTED;
  wire [10:0]NLW_U0_axis_wr_data_count_UNCONNECTED;
  wire [9:0]NLW_U0_data_count_UNCONNECTED;
  wire [31:0]NLW_U0_m_axi_araddr_UNCONNECTED;
  wire [1:0]NLW_U0_m_axi_arburst_UNCONNECTED;
  wire [3:0]NLW_U0_m_axi_arcache_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_arid_UNCONNECTED;
  wire [7:0]NLW_U0_m_axi_arlen_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_arlock_UNCONNECTED;
  wire [2:0]NLW_U0_m_axi_arprot_UNCONNECTED;
  wire [3:0]NLW_U0_m_axi_arqos_UNCONNECTED;
  wire [3:0]NLW_U0_m_axi_arregion_UNCONNECTED;
  wire [2:0]NLW_U0_m_axi_arsize_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_aruser_UNCONNECTED;
  wire [31:0]NLW_U0_m_axi_awaddr_UNCONNECTED;
  wire [1:0]NLW_U0_m_axi_awburst_UNCONNECTED;
  wire [3:0]NLW_U0_m_axi_awcache_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_awid_UNCONNECTED;
  wire [7:0]NLW_U0_m_axi_awlen_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_awlock_UNCONNECTED;
  wire [2:0]NLW_U0_m_axi_awprot_UNCONNECTED;
  wire [3:0]NLW_U0_m_axi_awqos_UNCONNECTED;
  wire [3:0]NLW_U0_m_axi_awregion_UNCONNECTED;
  wire [2:0]NLW_U0_m_axi_awsize_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_awuser_UNCONNECTED;
  wire [63:0]NLW_U0_m_axi_wdata_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_wid_UNCONNECTED;
  wire [7:0]NLW_U0_m_axi_wstrb_UNCONNECTED;
  wire [0:0]NLW_U0_m_axi_wuser_UNCONNECTED;
  wire [7:0]NLW_U0_m_axis_tdata_UNCONNECTED;
  wire [0:0]NLW_U0_m_axis_tdest_UNCONNECTED;
  wire [0:0]NLW_U0_m_axis_tid_UNCONNECTED;
  wire [0:0]NLW_U0_m_axis_tkeep_UNCONNECTED;
  wire [0:0]NLW_U0_m_axis_tstrb_UNCONNECTED;
  wire [3:0]NLW_U0_m_axis_tuser_UNCONNECTED;
  wire [8:0]NLW_U0_rd_data_count_UNCONNECTED;
  wire [0:0]NLW_U0_s_axi_bid_UNCONNECTED;
  wire [1:0]NLW_U0_s_axi_bresp_UNCONNECTED;
  wire [0:0]NLW_U0_s_axi_buser_UNCONNECTED;
  wire [63:0]NLW_U0_s_axi_rdata_UNCONNECTED;
  wire [0:0]NLW_U0_s_axi_rid_UNCONNECTED;
  wire [1:0]NLW_U0_s_axi_rresp_UNCONNECTED;
  wire [0:0]NLW_U0_s_axi_ruser_UNCONNECTED;
  wire [9:0]NLW_U0_wr_data_count_UNCONNECTED;

  (* C_ADD_NGC_CONSTRAINT = "0" *) 
  (* C_APPLICATION_TYPE_AXIS = "0" *) 
  (* C_APPLICATION_TYPE_RACH = "0" *) 
  (* C_APPLICATION_TYPE_RDCH = "0" *) 
  (* C_APPLICATION_TYPE_WACH = "0" *) 
  (* C_APPLICATION_TYPE_WDCH = "0" *) 
  (* C_APPLICATION_TYPE_WRCH = "0" *) 
  (* C_AXIS_TDATA_WIDTH = "8" *) 
  (* C_AXIS_TDEST_WIDTH = "1" *) 
  (* C_AXIS_TID_WIDTH = "1" *) 
  (* C_AXIS_TKEEP_WIDTH = "1" *) 
  (* C_AXIS_TSTRB_WIDTH = "1" *) 
  (* C_AXIS_TUSER_WIDTH = "4" *) 
  (* C_AXIS_TYPE = "0" *) 
  (* C_AXI_ADDR_WIDTH = "32" *) 
  (* C_AXI_ARUSER_WIDTH = "1" *) 
  (* C_AXI_AWUSER_WIDTH = "1" *) 
  (* C_AXI_BUSER_WIDTH = "1" *) 
  (* C_AXI_DATA_WIDTH = "64" *) 
  (* C_AXI_ID_WIDTH = "1" *) 
  (* C_AXI_LEN_WIDTH = "8" *) 
  (* C_AXI_LOCK_WIDTH = "1" *) 
  (* C_AXI_RUSER_WIDTH = "1" *) 
  (* C_AXI_TYPE = "1" *) 
  (* C_AXI_WUSER_WIDTH = "1" *) 
  (* C_COMMON_CLOCK = "0" *) 
  (* C_COUNT_TYPE = "0" *) 
  (* C_DATA_COUNT_WIDTH = "10" *) 
  (* C_DEFAULT_VALUE = "BlankString" *) 
  (* C_DIN_WIDTH = "8" *) 
  (* C_DIN_WIDTH_AXIS = "1" *) 
  (* C_DIN_WIDTH_RACH = "32" *) 
  (* C_DIN_WIDTH_RDCH = "64" *) 
  (* C_DIN_WIDTH_WACH = "1" *) 
  (* C_DIN_WIDTH_WDCH = "64" *) 
  (* C_DIN_WIDTH_WRCH = "2" *) 
  (* C_DOUT_RST_VAL = "0" *) 
  (* C_DOUT_WIDTH = "16" *) 
  (* C_ENABLE_RLOCS = "0" *) 
  (* C_ENABLE_RST_SYNC = "1" *) 
  (* C_EN_SAFETY_CKT = "0" *) 
  (* C_ERROR_INJECTION_TYPE = "0" *) 
  (* C_ERROR_INJECTION_TYPE_AXIS = "0" *) 
  (* C_ERROR_INJECTION_TYPE_RACH = "0" *) 
  (* C_ERROR_INJECTION_TYPE_RDCH = "0" *) 
  (* C_ERROR_INJECTION_TYPE_WACH = "0" *) 
  (* C_ERROR_INJECTION_TYPE_WDCH = "0" *) 
  (* C_ERROR_INJECTION_TYPE_WRCH = "0" *) 
  (* C_FAMILY = "zynq" *) 
  (* C_FULL_FLAGS_RST_VAL = "0" *) 
  (* C_HAS_ALMOST_EMPTY = "0" *) 
  (* C_HAS_ALMOST_FULL = "0" *) 
  (* C_HAS_AXIS_TDATA = "1" *) 
  (* C_HAS_AXIS_TDEST = "0" *) 
  (* C_HAS_AXIS_TID = "0" *) 
  (* C_HAS_AXIS_TKEEP = "0" *) 
  (* C_HAS_AXIS_TLAST = "0" *) 
  (* C_HAS_AXIS_TREADY = "1" *) 
  (* C_HAS_AXIS_TSTRB = "0" *) 
  (* C_HAS_AXIS_TUSER = "1" *) 
  (* C_HAS_AXI_ARUSER = "0" *) 
  (* C_HAS_AXI_AWUSER = "0" *) 
  (* C_HAS_AXI_BUSER = "0" *) 
  (* C_HAS_AXI_ID = "0" *) 
  (* C_HAS_AXI_RD_CHANNEL = "1" *) 
  (* C_HAS_AXI_RUSER = "0" *) 
  (* C_HAS_AXI_WR_CHANNEL = "1" *) 
  (* C_HAS_AXI_WUSER = "0" *) 
  (* C_HAS_BACKUP = "0" *) 
  (* C_HAS_DATA_COUNT = "0" *) 
  (* C_HAS_DATA_COUNTS_AXIS = "0" *) 
  (* C_HAS_DATA_COUNTS_RACH = "0" *) 
  (* C_HAS_DATA_COUNTS_RDCH = "0" *) 
  (* C_HAS_DATA_COUNTS_WACH = "0" *) 
  (* C_HAS_DATA_COUNTS_WDCH = "0" *) 
  (* C_HAS_DATA_COUNTS_WRCH = "0" *) 
  (* C_HAS_INT_CLK = "0" *) 
  (* C_HAS_MASTER_CE = "0" *) 
  (* C_HAS_MEMINIT_FILE = "0" *) 
  (* C_HAS_OVERFLOW = "0" *) 
  (* C_HAS_PROG_FLAGS_AXIS = "0" *) 
  (* C_HAS_PROG_FLAGS_RACH = "0" *) 
  (* C_HAS_PROG_FLAGS_RDCH = "0" *) 
  (* C_HAS_PROG_FLAGS_WACH = "0" *) 
  (* C_HAS_PROG_FLAGS_WDCH = "0" *) 
  (* C_HAS_PROG_FLAGS_WRCH = "0" *) 
  (* C_HAS_RD_DATA_COUNT = "0" *) 
  (* C_HAS_RD_RST = "0" *) 
  (* C_HAS_RST = "0" *) 
  (* C_HAS_SLAVE_CE = "0" *) 
  (* C_HAS_SRST = "0" *) 
  (* C_HAS_UNDERFLOW = "0" *) 
  (* C_HAS_VALID = "0" *) 
  (* C_HAS_WR_ACK = "0" *) 
  (* C_HAS_WR_DATA_COUNT = "0" *) 
  (* C_HAS_WR_RST = "0" *) 
  (* C_IMPLEMENTATION_TYPE = "2" *) 
  (* C_IMPLEMENTATION_TYPE_AXIS = "1" *) 
  (* C_IMPLEMENTATION_TYPE_RACH = "1" *) 
  (* C_IMPLEMENTATION_TYPE_RDCH = "1" *) 
  (* C_IMPLEMENTATION_TYPE_WACH = "1" *) 
  (* C_IMPLEMENTATION_TYPE_WDCH = "1" *) 
  (* C_IMPLEMENTATION_TYPE_WRCH = "1" *) 
  (* C_INIT_WR_PNTR_VAL = "0" *) 
  (* C_INTERFACE_TYPE = "0" *) 
  (* C_MEMORY_TYPE = "1" *) 
  (* C_MIF_FILE_NAME = "BlankString" *) 
  (* C_MSGON_VAL = "1" *) 
  (* C_OPTIMIZATION_MODE = "0" *) 
  (* C_OVERFLOW_LOW = "0" *) 
  (* C_POWER_SAVING_MODE = "0" *) 
  (* C_PRELOAD_LATENCY = "0" *) 
  (* C_PRELOAD_REGS = "1" *) 
  (* C_PRIM_FIFO_TYPE = "1kx18" *) 
  (* C_PRIM_FIFO_TYPE_AXIS = "1kx18" *) 
  (* C_PRIM_FIFO_TYPE_RACH = "512x36" *) 
  (* C_PRIM_FIFO_TYPE_RDCH = "1kx36" *) 
  (* C_PRIM_FIFO_TYPE_WACH = "512x36" *) 
  (* C_PRIM_FIFO_TYPE_WDCH = "1kx36" *) 
  (* C_PRIM_FIFO_TYPE_WRCH = "512x36" *) 
  (* C_PROG_EMPTY_THRESH_ASSERT_VAL = "4" *) 
  (* C_PROG_EMPTY_THRESH_ASSERT_VAL_AXIS = "1022" *) 
  (* C_PROG_EMPTY_THRESH_ASSERT_VAL_RACH = "1022" *) 
  (* C_PROG_EMPTY_THRESH_ASSERT_VAL_RDCH = "1022" *) 
  (* C_PROG_EMPTY_THRESH_ASSERT_VAL_WACH = "1022" *) 
  (* C_PROG_EMPTY_THRESH_ASSERT_VAL_WDCH = "1022" *) 
  (* C_PROG_EMPTY_THRESH_ASSERT_VAL_WRCH = "1022" *) 
  (* C_PROG_EMPTY_THRESH_NEGATE_VAL = "5" *) 
  (* C_PROG_EMPTY_TYPE = "0" *) 
  (* C_PROG_EMPTY_TYPE_AXIS = "0" *) 
  (* C_PROG_EMPTY_TYPE_RACH = "0" *) 
  (* C_PROG_EMPTY_TYPE_RDCH = "0" *) 
  (* C_PROG_EMPTY_TYPE_WACH = "0" *) 
  (* C_PROG_EMPTY_TYPE_WDCH = "0" *) 
  (* C_PROG_EMPTY_TYPE_WRCH = "0" *) 
  (* C_PROG_FULL_THRESH_ASSERT_VAL = "1023" *) 
  (* C_PROG_FULL_THRESH_ASSERT_VAL_AXIS = "1023" *) 
  (* C_PROG_FULL_THRESH_ASSERT_VAL_RACH = "1023" *) 
  (* C_PROG_FULL_THRESH_ASSERT_VAL_RDCH = "1023" *) 
  (* C_PROG_FULL_THRESH_ASSERT_VAL_WACH = "1023" *) 
  (* C_PROG_FULL_THRESH_ASSERT_VAL_WDCH = "1023" *) 
  (* C_PROG_FULL_THRESH_ASSERT_VAL_WRCH = "1023" *) 
  (* C_PROG_FULL_THRESH_NEGATE_VAL = "1022" *) 
  (* C_PROG_FULL_TYPE = "0" *) 
  (* C_PROG_FULL_TYPE_AXIS = "0" *) 
  (* C_PROG_FULL_TYPE_RACH = "0" *) 
  (* C_PROG_FULL_TYPE_RDCH = "0" *) 
  (* C_PROG_FULL_TYPE_WACH = "0" *) 
  (* C_PROG_FULL_TYPE_WDCH = "0" *) 
  (* C_PROG_FULL_TYPE_WRCH = "0" *) 
  (* C_RACH_TYPE = "0" *) 
  (* C_RDCH_TYPE = "0" *) 
  (* C_RD_DATA_COUNT_WIDTH = "9" *) 
  (* C_RD_DEPTH = "512" *) 
  (* C_RD_FREQ = "1" *) 
  (* C_RD_PNTR_WIDTH = "9" *) 
  (* C_REG_SLICE_MODE_AXIS = "0" *) 
  (* C_REG_SLICE_MODE_RACH = "0" *) 
  (* C_REG_SLICE_MODE_RDCH = "0" *) 
  (* C_REG_SLICE_MODE_WACH = "0" *) 
  (* C_REG_SLICE_MODE_WDCH = "0" *) 
  (* C_REG_SLICE_MODE_WRCH = "0" *) 
  (* C_SELECT_XPM = "0" *) 
  (* C_SYNCHRONIZER_STAGE = "2" *) 
  (* C_UNDERFLOW_LOW = "0" *) 
  (* C_USE_COMMON_OVERFLOW = "0" *) 
  (* C_USE_COMMON_UNDERFLOW = "0" *) 
  (* C_USE_DEFAULT_SETTINGS = "0" *) 
  (* C_USE_DOUT_RST = "0" *) 
  (* C_USE_ECC = "0" *) 
  (* C_USE_ECC_AXIS = "0" *) 
  (* C_USE_ECC_RACH = "0" *) 
  (* C_USE_ECC_RDCH = "0" *) 
  (* C_USE_ECC_WACH = "0" *) 
  (* C_USE_ECC_WDCH = "0" *) 
  (* C_USE_ECC_WRCH = "0" *) 
  (* C_USE_EMBEDDED_REG = "0" *) 
  (* C_USE_FIFO16_FLAGS = "0" *) 
  (* C_USE_FWFT_DATA_COUNT = "0" *) 
  (* C_USE_PIPELINE_REG = "0" *) 
  (* C_VALID_LOW = "0" *) 
  (* C_WACH_TYPE = "0" *) 
  (* C_WDCH_TYPE = "0" *) 
  (* C_WRCH_TYPE = "0" *) 
  (* C_WR_ACK_LOW = "0" *) 
  (* C_WR_DATA_COUNT_WIDTH = "10" *) 
  (* C_WR_DEPTH = "1024" *) 
  (* C_WR_DEPTH_AXIS = "1024" *) 
  (* C_WR_DEPTH_RACH = "16" *) 
  (* C_WR_DEPTH_RDCH = "1024" *) 
  (* C_WR_DEPTH_WACH = "16" *) 
  (* C_WR_DEPTH_WDCH = "1024" *) 
  (* C_WR_DEPTH_WRCH = "16" *) 
  (* C_WR_FREQ = "1" *) 
  (* C_WR_PNTR_WIDTH = "10" *) 
  (* C_WR_PNTR_WIDTH_AXIS = "10" *) 
  (* C_WR_PNTR_WIDTH_RACH = "4" *) 
  (* C_WR_PNTR_WIDTH_RDCH = "10" *) 
  (* C_WR_PNTR_WIDTH_WACH = "4" *) 
  (* C_WR_PNTR_WIDTH_WDCH = "10" *) 
  (* C_WR_PNTR_WIDTH_WRCH = "4" *) 
  (* C_WR_RESPONSE_LATENCY = "1" *) 
  (* is_du_within_envelope = "true" *) 
  fifo_8x16_1024_fifo_generator_v13_2_5 U0
       (.almost_empty(NLW_U0_almost_empty_UNCONNECTED),
        .almost_full(NLW_U0_almost_full_UNCONNECTED),
        .axi_ar_data_count(NLW_U0_axi_ar_data_count_UNCONNECTED[4:0]),
        .axi_ar_dbiterr(NLW_U0_axi_ar_dbiterr_UNCONNECTED),
        .axi_ar_injectdbiterr(1'b0),
        .axi_ar_injectsbiterr(1'b0),
        .axi_ar_overflow(NLW_U0_axi_ar_overflow_UNCONNECTED),
        .axi_ar_prog_empty(NLW_U0_axi_ar_prog_empty_UNCONNECTED),
        .axi_ar_prog_empty_thresh({1'b0,1'b0,1'b0,1'b0}),
        .axi_ar_prog_full(NLW_U0_axi_ar_prog_full_UNCONNECTED),
        .axi_ar_prog_full_thresh({1'b0,1'b0,1'b0,1'b0}),
        .axi_ar_rd_data_count(NLW_U0_axi_ar_rd_data_count_UNCONNECTED[4:0]),
        .axi_ar_sbiterr(NLW_U0_axi_ar_sbiterr_UNCONNECTED),
        .axi_ar_underflow(NLW_U0_axi_ar_underflow_UNCONNECTED),
        .axi_ar_wr_data_count(NLW_U0_axi_ar_wr_data_count_UNCONNECTED[4:0]),
        .axi_aw_data_count(NLW_U0_axi_aw_data_count_UNCONNECTED[4:0]),
        .axi_aw_dbiterr(NLW_U0_axi_aw_dbiterr_UNCONNECTED),
        .axi_aw_injectdbiterr(1'b0),
        .axi_aw_injectsbiterr(1'b0),
        .axi_aw_overflow(NLW_U0_axi_aw_overflow_UNCONNECTED),
        .axi_aw_prog_empty(NLW_U0_axi_aw_prog_empty_UNCONNECTED),
        .axi_aw_prog_empty_thresh({1'b0,1'b0,1'b0,1'b0}),
        .axi_aw_prog_full(NLW_U0_axi_aw_prog_full_UNCONNECTED),
        .axi_aw_prog_full_thresh({1'b0,1'b0,1'b0,1'b0}),
        .axi_aw_rd_data_count(NLW_U0_axi_aw_rd_data_count_UNCONNECTED[4:0]),
        .axi_aw_sbiterr(NLW_U0_axi_aw_sbiterr_UNCONNECTED),
        .axi_aw_underflow(NLW_U0_axi_aw_underflow_UNCONNECTED),
        .axi_aw_wr_data_count(NLW_U0_axi_aw_wr_data_count_UNCONNECTED[4:0]),
        .axi_b_data_count(NLW_U0_axi_b_data_count_UNCONNECTED[4:0]),
        .axi_b_dbiterr(NLW_U0_axi_b_dbiterr_UNCONNECTED),
        .axi_b_injectdbiterr(1'b0),
        .axi_b_injectsbiterr(1'b0),
        .axi_b_overflow(NLW_U0_axi_b_overflow_UNCONNECTED),
        .axi_b_prog_empty(NLW_U0_axi_b_prog_empty_UNCONNECTED),
        .axi_b_prog_empty_thresh({1'b0,1'b0,1'b0,1'b0}),
        .axi_b_prog_full(NLW_U0_axi_b_prog_full_UNCONNECTED),
        .axi_b_prog_full_thresh({1'b0,1'b0,1'b0,1'b0}),
        .axi_b_rd_data_count(NLW_U0_axi_b_rd_data_count_UNCONNECTED[4:0]),
        .axi_b_sbiterr(NLW_U0_axi_b_sbiterr_UNCONNECTED),
        .axi_b_underflow(NLW_U0_axi_b_underflow_UNCONNECTED),
        .axi_b_wr_data_count(NLW_U0_axi_b_wr_data_count_UNCONNECTED[4:0]),
        .axi_r_data_count(NLW_U0_axi_r_data_count_UNCONNECTED[10:0]),
        .axi_r_dbiterr(NLW_U0_axi_r_dbiterr_UNCONNECTED),
        .axi_r_injectdbiterr(1'b0),
        .axi_r_injectsbiterr(1'b0),
        .axi_r_overflow(NLW_U0_axi_r_overflow_UNCONNECTED),
        .axi_r_prog_empty(NLW_U0_axi_r_prog_empty_UNCONNECTED),
        .axi_r_prog_empty_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .axi_r_prog_full(NLW_U0_axi_r_prog_full_UNCONNECTED),
        .axi_r_prog_full_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .axi_r_rd_data_count(NLW_U0_axi_r_rd_data_count_UNCONNECTED[10:0]),
        .axi_r_sbiterr(NLW_U0_axi_r_sbiterr_UNCONNECTED),
        .axi_r_underflow(NLW_U0_axi_r_underflow_UNCONNECTED),
        .axi_r_wr_data_count(NLW_U0_axi_r_wr_data_count_UNCONNECTED[10:0]),
        .axi_w_data_count(NLW_U0_axi_w_data_count_UNCONNECTED[10:0]),
        .axi_w_dbiterr(NLW_U0_axi_w_dbiterr_UNCONNECTED),
        .axi_w_injectdbiterr(1'b0),
        .axi_w_injectsbiterr(1'b0),
        .axi_w_overflow(NLW_U0_axi_w_overflow_UNCONNECTED),
        .axi_w_prog_empty(NLW_U0_axi_w_prog_empty_UNCONNECTED),
        .axi_w_prog_empty_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .axi_w_prog_full(NLW_U0_axi_w_prog_full_UNCONNECTED),
        .axi_w_prog_full_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .axi_w_rd_data_count(NLW_U0_axi_w_rd_data_count_UNCONNECTED[10:0]),
        .axi_w_sbiterr(NLW_U0_axi_w_sbiterr_UNCONNECTED),
        .axi_w_underflow(NLW_U0_axi_w_underflow_UNCONNECTED),
        .axi_w_wr_data_count(NLW_U0_axi_w_wr_data_count_UNCONNECTED[10:0]),
        .axis_data_count(NLW_U0_axis_data_count_UNCONNECTED[10:0]),
        .axis_dbiterr(NLW_U0_axis_dbiterr_UNCONNECTED),
        .axis_injectdbiterr(1'b0),
        .axis_injectsbiterr(1'b0),
        .axis_overflow(NLW_U0_axis_overflow_UNCONNECTED),
        .axis_prog_empty(NLW_U0_axis_prog_empty_UNCONNECTED),
        .axis_prog_empty_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .axis_prog_full(NLW_U0_axis_prog_full_UNCONNECTED),
        .axis_prog_full_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .axis_rd_data_count(NLW_U0_axis_rd_data_count_UNCONNECTED[10:0]),
        .axis_sbiterr(NLW_U0_axis_sbiterr_UNCONNECTED),
        .axis_underflow(NLW_U0_axis_underflow_UNCONNECTED),
        .axis_wr_data_count(NLW_U0_axis_wr_data_count_UNCONNECTED[10:0]),
        .backup(1'b0),
        .backup_marker(1'b0),
        .clk(1'b0),
        .data_count(NLW_U0_data_count_UNCONNECTED[9:0]),
        .dbiterr(NLW_U0_dbiterr_UNCONNECTED),
        .din(din),
        .dout(dout),
        .empty(empty),
        .full(full),
        .injectdbiterr(1'b0),
        .injectsbiterr(1'b0),
        .int_clk(1'b0),
        .m_aclk(1'b0),
        .m_aclk_en(1'b0),
        .m_axi_araddr(NLW_U0_m_axi_araddr_UNCONNECTED[31:0]),
        .m_axi_arburst(NLW_U0_m_axi_arburst_UNCONNECTED[1:0]),
        .m_axi_arcache(NLW_U0_m_axi_arcache_UNCONNECTED[3:0]),
        .m_axi_arid(NLW_U0_m_axi_arid_UNCONNECTED[0]),
        .m_axi_arlen(NLW_U0_m_axi_arlen_UNCONNECTED[7:0]),
        .m_axi_arlock(NLW_U0_m_axi_arlock_UNCONNECTED[0]),
        .m_axi_arprot(NLW_U0_m_axi_arprot_UNCONNECTED[2:0]),
        .m_axi_arqos(NLW_U0_m_axi_arqos_UNCONNECTED[3:0]),
        .m_axi_arready(1'b0),
        .m_axi_arregion(NLW_U0_m_axi_arregion_UNCONNECTED[3:0]),
        .m_axi_arsize(NLW_U0_m_axi_arsize_UNCONNECTED[2:0]),
        .m_axi_aruser(NLW_U0_m_axi_aruser_UNCONNECTED[0]),
        .m_axi_arvalid(NLW_U0_m_axi_arvalid_UNCONNECTED),
        .m_axi_awaddr(NLW_U0_m_axi_awaddr_UNCONNECTED[31:0]),
        .m_axi_awburst(NLW_U0_m_axi_awburst_UNCONNECTED[1:0]),
        .m_axi_awcache(NLW_U0_m_axi_awcache_UNCONNECTED[3:0]),
        .m_axi_awid(NLW_U0_m_axi_awid_UNCONNECTED[0]),
        .m_axi_awlen(NLW_U0_m_axi_awlen_UNCONNECTED[7:0]),
        .m_axi_awlock(NLW_U0_m_axi_awlock_UNCONNECTED[0]),
        .m_axi_awprot(NLW_U0_m_axi_awprot_UNCONNECTED[2:0]),
        .m_axi_awqos(NLW_U0_m_axi_awqos_UNCONNECTED[3:0]),
        .m_axi_awready(1'b0),
        .m_axi_awregion(NLW_U0_m_axi_awregion_UNCONNECTED[3:0]),
        .m_axi_awsize(NLW_U0_m_axi_awsize_UNCONNECTED[2:0]),
        .m_axi_awuser(NLW_U0_m_axi_awuser_UNCONNECTED[0]),
        .m_axi_awvalid(NLW_U0_m_axi_awvalid_UNCONNECTED),
        .m_axi_bid(1'b0),
        .m_axi_bready(NLW_U0_m_axi_bready_UNCONNECTED),
        .m_axi_bresp({1'b0,1'b0}),
        .m_axi_buser(1'b0),
        .m_axi_bvalid(1'b0),
        .m_axi_rdata({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .m_axi_rid(1'b0),
        .m_axi_rlast(1'b0),
        .m_axi_rready(NLW_U0_m_axi_rready_UNCONNECTED),
        .m_axi_rresp({1'b0,1'b0}),
        .m_axi_ruser(1'b0),
        .m_axi_rvalid(1'b0),
        .m_axi_wdata(NLW_U0_m_axi_wdata_UNCONNECTED[63:0]),
        .m_axi_wid(NLW_U0_m_axi_wid_UNCONNECTED[0]),
        .m_axi_wlast(NLW_U0_m_axi_wlast_UNCONNECTED),
        .m_axi_wready(1'b0),
        .m_axi_wstrb(NLW_U0_m_axi_wstrb_UNCONNECTED[7:0]),
        .m_axi_wuser(NLW_U0_m_axi_wuser_UNCONNECTED[0]),
        .m_axi_wvalid(NLW_U0_m_axi_wvalid_UNCONNECTED),
        .m_axis_tdata(NLW_U0_m_axis_tdata_UNCONNECTED[7:0]),
        .m_axis_tdest(NLW_U0_m_axis_tdest_UNCONNECTED[0]),
        .m_axis_tid(NLW_U0_m_axis_tid_UNCONNECTED[0]),
        .m_axis_tkeep(NLW_U0_m_axis_tkeep_UNCONNECTED[0]),
        .m_axis_tlast(NLW_U0_m_axis_tlast_UNCONNECTED),
        .m_axis_tready(1'b0),
        .m_axis_tstrb(NLW_U0_m_axis_tstrb_UNCONNECTED[0]),
        .m_axis_tuser(NLW_U0_m_axis_tuser_UNCONNECTED[3:0]),
        .m_axis_tvalid(NLW_U0_m_axis_tvalid_UNCONNECTED),
        .overflow(NLW_U0_overflow_UNCONNECTED),
        .prog_empty(NLW_U0_prog_empty_UNCONNECTED),
        .prog_empty_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .prog_empty_thresh_assert({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .prog_empty_thresh_negate({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .prog_full(NLW_U0_prog_full_UNCONNECTED),
        .prog_full_thresh({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .prog_full_thresh_assert({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .prog_full_thresh_negate({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .rd_clk(rd_clk),
        .rd_data_count(NLW_U0_rd_data_count_UNCONNECTED[8:0]),
        .rd_en(rd_en),
        .rd_rst(1'b0),
        .rd_rst_busy(NLW_U0_rd_rst_busy_UNCONNECTED),
        .rst(1'b0),
        .s_aclk(1'b0),
        .s_aclk_en(1'b0),
        .s_aresetn(1'b0),
        .s_axi_araddr({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arburst({1'b0,1'b0}),
        .s_axi_arcache({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arid(1'b0),
        .s_axi_arlen({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arlock(1'b0),
        .s_axi_arprot({1'b0,1'b0,1'b0}),
        .s_axi_arqos({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arready(NLW_U0_s_axi_arready_UNCONNECTED),
        .s_axi_arregion({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arsize({1'b0,1'b0,1'b0}),
        .s_axi_aruser(1'b0),
        .s_axi_arvalid(1'b0),
        .s_axi_awaddr({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awburst({1'b0,1'b0}),
        .s_axi_awcache({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awid(1'b0),
        .s_axi_awlen({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awlock(1'b0),
        .s_axi_awprot({1'b0,1'b0,1'b0}),
        .s_axi_awqos({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awready(NLW_U0_s_axi_awready_UNCONNECTED),
        .s_axi_awregion({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awsize({1'b0,1'b0,1'b0}),
        .s_axi_awuser(1'b0),
        .s_axi_awvalid(1'b0),
        .s_axi_bid(NLW_U0_s_axi_bid_UNCONNECTED[0]),
        .s_axi_bready(1'b0),
        .s_axi_bresp(NLW_U0_s_axi_bresp_UNCONNECTED[1:0]),
        .s_axi_buser(NLW_U0_s_axi_buser_UNCONNECTED[0]),
        .s_axi_bvalid(NLW_U0_s_axi_bvalid_UNCONNECTED),
        .s_axi_rdata(NLW_U0_s_axi_rdata_UNCONNECTED[63:0]),
        .s_axi_rid(NLW_U0_s_axi_rid_UNCONNECTED[0]),
        .s_axi_rlast(NLW_U0_s_axi_rlast_UNCONNECTED),
        .s_axi_rready(1'b0),
        .s_axi_rresp(NLW_U0_s_axi_rresp_UNCONNECTED[1:0]),
        .s_axi_ruser(NLW_U0_s_axi_ruser_UNCONNECTED[0]),
        .s_axi_rvalid(NLW_U0_s_axi_rvalid_UNCONNECTED),
        .s_axi_wdata({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_wid(1'b0),
        .s_axi_wlast(1'b0),
        .s_axi_wready(NLW_U0_s_axi_wready_UNCONNECTED),
        .s_axi_wstrb({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_wuser(1'b0),
        .s_axi_wvalid(1'b0),
        .s_axis_tdata({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axis_tdest(1'b0),
        .s_axis_tid(1'b0),
        .s_axis_tkeep(1'b0),
        .s_axis_tlast(1'b0),
        .s_axis_tready(NLW_U0_s_axis_tready_UNCONNECTED),
        .s_axis_tstrb(1'b0),
        .s_axis_tuser({1'b0,1'b0,1'b0,1'b0}),
        .s_axis_tvalid(1'b0),
        .sbiterr(NLW_U0_sbiterr_UNCONNECTED),
        .sleep(1'b0),
        .srst(1'b0),
        .underflow(NLW_U0_underflow_UNCONNECTED),
        .valid(NLW_U0_valid_UNCONNECTED),
        .wr_ack(NLW_U0_wr_ack_UNCONNECTED),
        .wr_clk(wr_clk),
        .wr_data_count(NLW_U0_wr_data_count_UNCONNECTED[9:0]),
        .wr_en(wr_en),
        .wr_rst(1'b0),
        .wr_rst_busy(NLW_U0_wr_rst_busy_UNCONNECTED));
endmodule

(* DEST_SYNC_FF = "2" *) (* INIT_SYNC_FF = "0" *) (* ORIG_REF_NAME = "xpm_cdc_gray" *) 
(* REG_OUTPUT = "1" *) (* SIM_ASSERT_CHK = "0" *) (* SIM_LOSSLESS_GRAY_CHK = "0" *) 
(* VERSION = "0" *) (* WIDTH = "10" *) (* XPM_MODULE = "TRUE" *) 
(* is_du_within_envelope = "true" *) (* keep_hierarchy = "true" *) (* xpm_cdc = "GRAY" *) 
module fifo_8x16_1024_xpm_cdc_gray
   (src_clk,
    src_in_bin,
    dest_clk,
    dest_out_bin);
  input src_clk;
  input [9:0]src_in_bin;
  input dest_clk;
  output [9:0]dest_out_bin;

  wire [9:0]async_path;
  wire [8:0]binval;
  wire dest_clk;
  (* RTL_KEEP = "true" *) (* async_reg = "true" *) (* xpm_cdc = "GRAY" *) wire [9:0]\dest_graysync_ff[0] ;
  (* RTL_KEEP = "true" *) (* async_reg = "true" *) (* xpm_cdc = "GRAY" *) wire [9:0]\dest_graysync_ff[1] ;
  wire [9:0]dest_out_bin;
  wire [8:0]gray_enc;
  wire src_clk;
  wire [9:0]src_in_bin;

  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][0] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[0]),
        .Q(\dest_graysync_ff[0] [0]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][1] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[1]),
        .Q(\dest_graysync_ff[0] [1]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][2] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[2]),
        .Q(\dest_graysync_ff[0] [2]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][3] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[3]),
        .Q(\dest_graysync_ff[0] [3]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][4] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[4]),
        .Q(\dest_graysync_ff[0] [4]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][5] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[5]),
        .Q(\dest_graysync_ff[0] [5]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][6] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[6]),
        .Q(\dest_graysync_ff[0] [6]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][7] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[7]),
        .Q(\dest_graysync_ff[0] [7]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][8] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[8]),
        .Q(\dest_graysync_ff[0] [8]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][9] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[9]),
        .Q(\dest_graysync_ff[0] [9]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][0] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [0]),
        .Q(\dest_graysync_ff[1] [0]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][1] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [1]),
        .Q(\dest_graysync_ff[1] [1]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][2] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [2]),
        .Q(\dest_graysync_ff[1] [2]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][3] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [3]),
        .Q(\dest_graysync_ff[1] [3]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][4] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [4]),
        .Q(\dest_graysync_ff[1] [4]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][5] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [5]),
        .Q(\dest_graysync_ff[1] [5]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][6] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [6]),
        .Q(\dest_graysync_ff[1] [6]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][7] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [7]),
        .Q(\dest_graysync_ff[1] [7]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][8] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [8]),
        .Q(\dest_graysync_ff[1] [8]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][9] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [9]),
        .Q(\dest_graysync_ff[1] [9]),
        .R(1'b0));
  LUT5 #(
    .INIT(32'h96696996)) 
    \dest_out_bin_ff[0]_i_1 
       (.I0(\dest_graysync_ff[1] [0]),
        .I1(\dest_graysync_ff[1] [2]),
        .I2(binval[4]),
        .I3(\dest_graysync_ff[1] [3]),
        .I4(\dest_graysync_ff[1] [1]),
        .O(binval[0]));
  LUT4 #(
    .INIT(16'h6996)) 
    \dest_out_bin_ff[1]_i_1 
       (.I0(\dest_graysync_ff[1] [1]),
        .I1(\dest_graysync_ff[1] [3]),
        .I2(binval[4]),
        .I3(\dest_graysync_ff[1] [2]),
        .O(binval[1]));
  LUT3 #(
    .INIT(8'h96)) 
    \dest_out_bin_ff[2]_i_1 
       (.I0(\dest_graysync_ff[1] [2]),
        .I1(binval[4]),
        .I2(\dest_graysync_ff[1] [3]),
        .O(binval[2]));
  LUT2 #(
    .INIT(4'h6)) 
    \dest_out_bin_ff[3]_i_1 
       (.I0(\dest_graysync_ff[1] [3]),
        .I1(binval[4]),
        .O(binval[3]));
  LUT6 #(
    .INIT(64'h6996966996696996)) 
    \dest_out_bin_ff[4]_i_1 
       (.I0(\dest_graysync_ff[1] [4]),
        .I1(\dest_graysync_ff[1] [6]),
        .I2(\dest_graysync_ff[1] [8]),
        .I3(\dest_graysync_ff[1] [9]),
        .I4(\dest_graysync_ff[1] [7]),
        .I5(\dest_graysync_ff[1] [5]),
        .O(binval[4]));
  LUT5 #(
    .INIT(32'h96696996)) 
    \dest_out_bin_ff[5]_i_1 
       (.I0(\dest_graysync_ff[1] [5]),
        .I1(\dest_graysync_ff[1] [7]),
        .I2(\dest_graysync_ff[1] [9]),
        .I3(\dest_graysync_ff[1] [8]),
        .I4(\dest_graysync_ff[1] [6]),
        .O(binval[5]));
  LUT4 #(
    .INIT(16'h6996)) 
    \dest_out_bin_ff[6]_i_1 
       (.I0(\dest_graysync_ff[1] [6]),
        .I1(\dest_graysync_ff[1] [8]),
        .I2(\dest_graysync_ff[1] [9]),
        .I3(\dest_graysync_ff[1] [7]),
        .O(binval[6]));
  LUT3 #(
    .INIT(8'h96)) 
    \dest_out_bin_ff[7]_i_1 
       (.I0(\dest_graysync_ff[1] [7]),
        .I1(\dest_graysync_ff[1] [9]),
        .I2(\dest_graysync_ff[1] [8]),
        .O(binval[7]));
  LUT2 #(
    .INIT(4'h6)) 
    \dest_out_bin_ff[8]_i_1 
       (.I0(\dest_graysync_ff[1] [8]),
        .I1(\dest_graysync_ff[1] [9]),
        .O(binval[8]));
  FDRE \dest_out_bin_ff_reg[0] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[0]),
        .Q(dest_out_bin[0]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[1] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[1]),
        .Q(dest_out_bin[1]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[2] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[2]),
        .Q(dest_out_bin[2]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[3] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[3]),
        .Q(dest_out_bin[3]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[4] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[4]),
        .Q(dest_out_bin[4]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[5] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[5]),
        .Q(dest_out_bin[5]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[6] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[6]),
        .Q(dest_out_bin[6]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[7] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[7]),
        .Q(dest_out_bin[7]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[8] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[8]),
        .Q(dest_out_bin[8]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[9] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[1] [9]),
        .Q(dest_out_bin[9]),
        .R(1'b0));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[0]_i_1 
       (.I0(src_in_bin[1]),
        .I1(src_in_bin[0]),
        .O(gray_enc[0]));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[1]_i_1 
       (.I0(src_in_bin[2]),
        .I1(src_in_bin[1]),
        .O(gray_enc[1]));
  (* SOFT_HLUTNM = "soft_lutpair1" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[2]_i_1 
       (.I0(src_in_bin[3]),
        .I1(src_in_bin[2]),
        .O(gray_enc[2]));
  (* SOFT_HLUTNM = "soft_lutpair1" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[3]_i_1 
       (.I0(src_in_bin[4]),
        .I1(src_in_bin[3]),
        .O(gray_enc[3]));
  (* SOFT_HLUTNM = "soft_lutpair2" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[4]_i_1 
       (.I0(src_in_bin[5]),
        .I1(src_in_bin[4]),
        .O(gray_enc[4]));
  (* SOFT_HLUTNM = "soft_lutpair2" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[5]_i_1 
       (.I0(src_in_bin[6]),
        .I1(src_in_bin[5]),
        .O(gray_enc[5]));
  (* SOFT_HLUTNM = "soft_lutpair3" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[6]_i_1 
       (.I0(src_in_bin[7]),
        .I1(src_in_bin[6]),
        .O(gray_enc[6]));
  (* SOFT_HLUTNM = "soft_lutpair3" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[7]_i_1 
       (.I0(src_in_bin[8]),
        .I1(src_in_bin[7]),
        .O(gray_enc[7]));
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[8]_i_1 
       (.I0(src_in_bin[9]),
        .I1(src_in_bin[8]),
        .O(gray_enc[8]));
  FDRE \src_gray_ff_reg[0] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[0]),
        .Q(async_path[0]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[1] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[1]),
        .Q(async_path[1]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[2] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[2]),
        .Q(async_path[2]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[3] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[3]),
        .Q(async_path[3]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[4] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[4]),
        .Q(async_path[4]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[5] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[5]),
        .Q(async_path[5]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[6] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[6]),
        .Q(async_path[6]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[7] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[7]),
        .Q(async_path[7]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[8] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[8]),
        .Q(async_path[8]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[9] 
       (.C(src_clk),
        .CE(1'b1),
        .D(src_in_bin[9]),
        .Q(async_path[9]),
        .R(1'b0));
endmodule

(* DEST_SYNC_FF = "2" *) (* INIT_SYNC_FF = "0" *) (* ORIG_REF_NAME = "xpm_cdc_gray" *) 
(* REG_OUTPUT = "1" *) (* SIM_ASSERT_CHK = "0" *) (* SIM_LOSSLESS_GRAY_CHK = "0" *) 
(* VERSION = "0" *) (* WIDTH = "9" *) (* XPM_MODULE = "TRUE" *) 
(* is_du_within_envelope = "true" *) (* keep_hierarchy = "true" *) (* xpm_cdc = "GRAY" *) 
module fifo_8x16_1024_xpm_cdc_gray__parameterized1
   (src_clk,
    src_in_bin,
    dest_clk,
    dest_out_bin);
  input src_clk;
  input [8:0]src_in_bin;
  input dest_clk;
  output [8:0]dest_out_bin;

  wire [8:0]async_path;
  wire [7:0]binval;
  wire dest_clk;
  (* RTL_KEEP = "true" *) (* async_reg = "true" *) (* xpm_cdc = "GRAY" *) wire [8:0]\dest_graysync_ff[0] ;
  (* RTL_KEEP = "true" *) (* async_reg = "true" *) (* xpm_cdc = "GRAY" *) wire [8:0]\dest_graysync_ff[1] ;
  wire [8:0]dest_out_bin;
  wire [7:0]gray_enc;
  wire src_clk;
  wire [8:0]src_in_bin;

  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][0] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[0]),
        .Q(\dest_graysync_ff[0] [0]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][1] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[1]),
        .Q(\dest_graysync_ff[0] [1]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][2] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[2]),
        .Q(\dest_graysync_ff[0] [2]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][3] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[3]),
        .Q(\dest_graysync_ff[0] [3]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][4] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[4]),
        .Q(\dest_graysync_ff[0] [4]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][5] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[5]),
        .Q(\dest_graysync_ff[0] [5]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][6] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[6]),
        .Q(\dest_graysync_ff[0] [6]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][7] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[7]),
        .Q(\dest_graysync_ff[0] [7]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[0][8] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(async_path[8]),
        .Q(\dest_graysync_ff[0] [8]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][0] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [0]),
        .Q(\dest_graysync_ff[1] [0]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][1] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [1]),
        .Q(\dest_graysync_ff[1] [1]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][2] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [2]),
        .Q(\dest_graysync_ff[1] [2]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][3] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [3]),
        .Q(\dest_graysync_ff[1] [3]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][4] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [4]),
        .Q(\dest_graysync_ff[1] [4]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][5] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [5]),
        .Q(\dest_graysync_ff[1] [5]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][6] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [6]),
        .Q(\dest_graysync_ff[1] [6]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][7] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [7]),
        .Q(\dest_graysync_ff[1] [7]),
        .R(1'b0));
  (* ASYNC_REG *) 
  (* KEEP = "true" *) 
  (* XPM_CDC = "GRAY" *) 
  FDRE \dest_graysync_ff_reg[1][8] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[0] [8]),
        .Q(\dest_graysync_ff[1] [8]),
        .R(1'b0));
  LUT4 #(
    .INIT(16'h6996)) 
    \dest_out_bin_ff[0]_i_1 
       (.I0(\dest_graysync_ff[1] [0]),
        .I1(\dest_graysync_ff[1] [2]),
        .I2(binval[3]),
        .I3(\dest_graysync_ff[1] [1]),
        .O(binval[0]));
  LUT3 #(
    .INIT(8'h96)) 
    \dest_out_bin_ff[1]_i_1 
       (.I0(\dest_graysync_ff[1] [1]),
        .I1(binval[3]),
        .I2(\dest_graysync_ff[1] [2]),
        .O(binval[1]));
  LUT2 #(
    .INIT(4'h6)) 
    \dest_out_bin_ff[2]_i_1 
       (.I0(\dest_graysync_ff[1] [2]),
        .I1(binval[3]),
        .O(binval[2]));
  LUT6 #(
    .INIT(64'h6996966996696996)) 
    \dest_out_bin_ff[3]_i_1 
       (.I0(\dest_graysync_ff[1] [3]),
        .I1(\dest_graysync_ff[1] [5]),
        .I2(\dest_graysync_ff[1] [7]),
        .I3(\dest_graysync_ff[1] [8]),
        .I4(\dest_graysync_ff[1] [6]),
        .I5(\dest_graysync_ff[1] [4]),
        .O(binval[3]));
  LUT5 #(
    .INIT(32'h96696996)) 
    \dest_out_bin_ff[4]_i_1 
       (.I0(\dest_graysync_ff[1] [4]),
        .I1(\dest_graysync_ff[1] [6]),
        .I2(\dest_graysync_ff[1] [8]),
        .I3(\dest_graysync_ff[1] [7]),
        .I4(\dest_graysync_ff[1] [5]),
        .O(binval[4]));
  LUT4 #(
    .INIT(16'h6996)) 
    \dest_out_bin_ff[5]_i_1 
       (.I0(\dest_graysync_ff[1] [5]),
        .I1(\dest_graysync_ff[1] [7]),
        .I2(\dest_graysync_ff[1] [8]),
        .I3(\dest_graysync_ff[1] [6]),
        .O(binval[5]));
  LUT3 #(
    .INIT(8'h96)) 
    \dest_out_bin_ff[6]_i_1 
       (.I0(\dest_graysync_ff[1] [6]),
        .I1(\dest_graysync_ff[1] [8]),
        .I2(\dest_graysync_ff[1] [7]),
        .O(binval[6]));
  LUT2 #(
    .INIT(4'h6)) 
    \dest_out_bin_ff[7]_i_1 
       (.I0(\dest_graysync_ff[1] [7]),
        .I1(\dest_graysync_ff[1] [8]),
        .O(binval[7]));
  FDRE \dest_out_bin_ff_reg[0] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[0]),
        .Q(dest_out_bin[0]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[1] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[1]),
        .Q(dest_out_bin[1]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[2] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[2]),
        .Q(dest_out_bin[2]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[3] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[3]),
        .Q(dest_out_bin[3]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[4] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[4]),
        .Q(dest_out_bin[4]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[5] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[5]),
        .Q(dest_out_bin[5]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[6] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[6]),
        .Q(dest_out_bin[6]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[7] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(binval[7]),
        .Q(dest_out_bin[7]),
        .R(1'b0));
  FDRE \dest_out_bin_ff_reg[8] 
       (.C(dest_clk),
        .CE(1'b1),
        .D(\dest_graysync_ff[1] [8]),
        .Q(dest_out_bin[8]),
        .R(1'b0));
  (* SOFT_HLUTNM = "soft_lutpair4" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[0]_i_1 
       (.I0(src_in_bin[1]),
        .I1(src_in_bin[0]),
        .O(gray_enc[0]));
  (* SOFT_HLUTNM = "soft_lutpair4" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[1]_i_1 
       (.I0(src_in_bin[2]),
        .I1(src_in_bin[1]),
        .O(gray_enc[1]));
  (* SOFT_HLUTNM = "soft_lutpair5" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[2]_i_1 
       (.I0(src_in_bin[3]),
        .I1(src_in_bin[2]),
        .O(gray_enc[2]));
  (* SOFT_HLUTNM = "soft_lutpair5" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[3]_i_1 
       (.I0(src_in_bin[4]),
        .I1(src_in_bin[3]),
        .O(gray_enc[3]));
  (* SOFT_HLUTNM = "soft_lutpair6" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[4]_i_1 
       (.I0(src_in_bin[5]),
        .I1(src_in_bin[4]),
        .O(gray_enc[4]));
  (* SOFT_HLUTNM = "soft_lutpair6" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[5]_i_1 
       (.I0(src_in_bin[6]),
        .I1(src_in_bin[5]),
        .O(gray_enc[5]));
  (* SOFT_HLUTNM = "soft_lutpair7" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[6]_i_1 
       (.I0(src_in_bin[7]),
        .I1(src_in_bin[6]),
        .O(gray_enc[6]));
  (* SOFT_HLUTNM = "soft_lutpair7" *) 
  LUT2 #(
    .INIT(4'h6)) 
    \src_gray_ff[7]_i_1 
       (.I0(src_in_bin[8]),
        .I1(src_in_bin[7]),
        .O(gray_enc[7]));
  FDRE \src_gray_ff_reg[0] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[0]),
        .Q(async_path[0]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[1] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[1]),
        .Q(async_path[1]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[2] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[2]),
        .Q(async_path[2]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[3] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[3]),
        .Q(async_path[3]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[4] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[4]),
        .Q(async_path[4]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[5] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[5]),
        .Q(async_path[5]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[6] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[6]),
        .Q(async_path[6]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[7] 
       (.C(src_clk),
        .CE(1'b1),
        .D(gray_enc[7]),
        .Q(async_path[7]),
        .R(1'b0));
  FDRE \src_gray_ff_reg[8] 
       (.C(src_clk),
        .CE(1'b1),
        .D(src_in_bin[8]),
        .Q(async_path[8]),
        .R(1'b0));
endmodule
`pragma protect begin_protected
`pragma protect version = 1
`pragma protect encrypt_agent = "XILINX"
`pragma protect encrypt_agent_info = "Xilinx Encryption Tool 2020.2"
`pragma protect key_keyowner="Cadence Design Systems.", key_keyname="cds_rsa_key", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=64)
`pragma protect key_block
QGLtnqZzRetDH6gCWT4Js6wuLlZfrNx/VJp3sfR2NF+cxypO5AxN0oDKLJJtmdrtE/ueNDg+Qf7Z
TqBNRojORA==

`pragma protect key_keyowner="Synopsys", key_keyname="SNPS-VCS-RSA-2", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=128)
`pragma protect key_block
B6Ger3hRvfjHkaJ+W8639Kl3TzC9TogLuklOXEiMNdc4Im+DjEUzxb3DKlzu0VW3zxZqjJ3+wsW/
LnRmPCESi5Y9eRJaLFXg79EMfoj4X+nTdHAP6yCfltBADKegZ12gpnB/8ey5yn2KA74LUtPC7jna
iyjqSfsWLGnz6UdXzwk=

`pragma protect key_keyowner="Aldec", key_keyname="ALDEC15_001", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
BX+DxgMPRyZbYojCUR9Sk8Lq+3ZigBz4yMFHQkmurfdfDzyTPJCE827eGiPyTenK1QPVhEtf9g06
0BFXq/0COPuU1BWJwdkz1c4dE6/exDwhvEh+hPx3vRY6z8fDEf6aGVIXrHDvrmddehe7yMSIpo+k
aXHR06EEdfHCFY4TggYwhcJVXjkE+ApsVuyfmEfPmYjo8hCWyQyBsUWIOY03q1+MvUjjsmTwgs9g
fh5MY9ToaLfoJxPKdCpsqrBX4LJ+VDGFlAqIcqHTE2jCmPiToZAFXB7fzf1wDjFCBlJyFVDBGi0i
m+CouLSb7X1mvVhdDZgNrZDJMV688Bu3o54vew==

`pragma protect key_keyowner="ATRENTA", key_keyname="ATR-SG-2015-RSA-3", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
DaIU/Ddc8USbZ2mURzujJDWDH1JbHl5tFVOOQ2aVaUPIA71yyE38OXVLEtF8rNmujYH30nEeQ+FV
LVJ16aaHw+iiuaqorTM3K5KLohVlN+WlcEtSXHuPNHjw8ddqtzpaX7pH1zqZH+YmfCL5oaNLqDH4
rkBnUl0/Gm/hzSwKjYhXGQFYQ+gGP99OjXakzrAqZzp/Iq4gt+Z5902/JV9thd/isHQImJ0QyK8M
EKM579iPAfXGes2mbiNYHcvDmSPYmW1zlhOE++N1EKeea7j/msnKeyhlC+hGE4Xfn4TVvqgQexCT
rp/wS/MosY6WH1aKFQlFH2hEppA7KXUaQlvG+w==

`pragma protect key_keyowner="Mentor Graphics Corporation", key_keyname="MGC-VELOCE-RSA", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=128)
`pragma protect key_block
XmWoAt4X8hrCJ5yTyug4ajJW5UhfkLNibzjihWzZ4Cr9hQSvWZoTc8rjGsLPbz6Le+/9iI5KxecS
eR0wiAO+G2IkwhZgVBeZdKoFnlnTVAyLjk9wMAFXNyJZM6b1NDbfXlPcUsC6JePvPlwwdWknkSsC
r3KvgkWAS+O3xvRmaNw=

`pragma protect key_keyowner="Mentor Graphics Corporation", key_keyname="MGC-VERIF-SIM-RSA-2", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
Hw3Y+rShKrXiUViyNU1/O2qv6TgheLHBnFMj1i9MUGrHYqh9pLfLYUgWR7S2vj4jv4S+Ks0BpP4p
dKEqVAFmTCfQNEUHaVcFPkOHgig6L4mhLY6HUUKJoRgiQepgLi/W3V+ZZPQSQFkB3CU4MsJzhXvR
yLcpDriZy8cnAHD87Zi5DrNGBzj3kigJeM0du6lCQbxtF5aEdoaNP+YTnIFtcqYhoYnswQlYt0sV
HKgFA8VzqzL5WYnpH7+1IKmFkJBHkyqHCa9wPK0qCKnxkuDj70YzPVqQ+cocdKU+/gNdpCOdZlci
F2HTxrgfrXndJru3TiDqu4UavqAe0MNuFp3t0w==

`pragma protect key_keyowner="Real Intent", key_keyname="RI-RSA-KEY-1", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
XPVggoWL6aXz+MpODTOZhEUQDa0vfEnUDaYeEHXm2vGyqKJujN2c/FFAFBeBYdJATLsIsQ+BqoPc
pBbcFYXDBfOtFIW2dH6Y1OoD65KyJ/hAq8coa21kFgq4hFat5vzZ2iIfkCpTUr4vDZO7Xne8cZO9
WsHffoTCt5rS59wWm2b8I5R8Eh2TUbQg3RCyrcnD66cvcEnlXe1CNMQ4/loVJpA4IBinBf820Wjc
vw2fZbGI0jXC+ACSHOviH63Xwmn+aRV5Ppkup7IYoon/ieKapRQeASu3TTY37xSBXiInSdtMTzJ6
+4GfO4eSHVriCk/sWbuTBzfRzoSShrnHjzz5LA==

`pragma protect key_keyowner="Xilinx", key_keyname="xilinxt_2020_08", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
L78XuiswVcgO2gtebzL7SA9BC/jJGAM0v6S9pzmyqL+QYzRneiYeGyDmsW33jEVVSTuNjTXkBLY7
yTOKQruatwe4V0OLi6174saSAmPgerSV1GyLP7KhmusLV/N61avC9TPam+tekhKeE0tds4EnJ3et
4JdLh+SE4Z4pcuqCjB5MFneIYKKWDx7siU6oesAQtoSJOesfMchX63MhOjOHFP/ch+1gHv3T45hg
IGF7V7TrdREVE4f9631tlVJ1o2Dypsmo/76Itz5WCGlTMjAnWXN8IXxKN+PZ3dyt1wjrZm2P/td+
xiGszFnSLrRvw/HferwtSmRx8q0fiHZ88roGTw==

`pragma protect key_keyowner="Metrics Technologies Inc.", key_keyname="DSim", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
kDX5kq2QEe25429T6vQqBCFvV1McKTJRYfK99ymVNK2GGvGLXSzgwJHwB2fj9rM0wme3zYYY0vQR
x+9F4L7KLlOVY6qY3LB59uDzyXBI3mMZaS905HXHJkdZHWtQWpfHhl27LqL+8FSluaD6F+KFfYOV
CwIOVuCIp/XjxFXpNBik7YiPt4kHOlDA97IXNLnYUn/g1csGqeNWce4UTne50ggWvLYGbTFGmTjT
N67TpUiGRVRCSv8Tax72GWFIMFZk3Tlp68ZUSQEybZMWX1U9XdMdtxfvNGhf8mi5jQJ2SupSzKu4
T/+53IN9T8aLePAiGBKKG1ZBj4y1ZyYA7XYvjw==

`pragma protect data_method = "AES128-CBC"
`pragma protect encoding = (enctype = "BASE64", line_length = 76, bytes = 103408)
`pragma protect data_block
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
A8ZOSh06EdYc1Q==
`pragma protect end_protected
`ifndef GLBL
`define GLBL
`timescale  1 ps / 1 ps

module glbl ();

    parameter ROC_WIDTH = 100000;
    parameter TOC_WIDTH = 0;
    parameter GRES_WIDTH = 10000;
    parameter GRES_START = 10000;

//--------   STARTUP Globals --------------
    wire GSR;
    wire GTS;
    wire GWE;
    wire PRLD;
    wire GRESTORE;
    tri1 p_up_tmp;
    tri (weak1, strong0) PLL_LOCKG = p_up_tmp;

    wire PROGB_GLBL;
    wire CCLKO_GLBL;
    wire FCSBO_GLBL;
    wire [3:0] DO_GLBL;
    wire [3:0] DI_GLBL;
   
    reg GSR_int;
    reg GTS_int;
    reg PRLD_int;
    reg GRESTORE_int;

//--------   JTAG Globals --------------
    wire JTAG_TDO_GLBL;
    wire JTAG_TCK_GLBL;
    wire JTAG_TDI_GLBL;
    wire JTAG_TMS_GLBL;
    wire JTAG_TRST_GLBL;

    reg JTAG_CAPTURE_GLBL;
    reg JTAG_RESET_GLBL;
    reg JTAG_SHIFT_GLBL;
    reg JTAG_UPDATE_GLBL;
    reg JTAG_RUNTEST_GLBL;

    reg JTAG_SEL1_GLBL = 0;
    reg JTAG_SEL2_GLBL = 0 ;
    reg JTAG_SEL3_GLBL = 0;
    reg JTAG_SEL4_GLBL = 0;

    reg JTAG_USER_TDO1_GLBL = 1'bz;
    reg JTAG_USER_TDO2_GLBL = 1'bz;
    reg JTAG_USER_TDO3_GLBL = 1'bz;
    reg JTAG_USER_TDO4_GLBL = 1'bz;

    assign (strong1, weak0) GSR = GSR_int;
    assign (strong1, weak0) GTS = GTS_int;
    assign (weak1, weak0) PRLD = PRLD_int;
    assign (strong1, weak0) GRESTORE = GRESTORE_int;

    initial begin
	GSR_int = 1'b1;
	PRLD_int = 1'b1;
	#(ROC_WIDTH)
	GSR_int = 1'b0;
	PRLD_int = 1'b0;
    end

    initial begin
	GTS_int = 1'b1;
	#(TOC_WIDTH)
	GTS_int = 1'b0;
    end

    initial begin 
	GRESTORE_int = 1'b0;
	#(GRES_START);
	GRESTORE_int = 1'b1;
	#(GRES_WIDTH);
	GRESTORE_int = 1'b0;
    end

endmodule
`endif
