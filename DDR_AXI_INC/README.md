# DDR_AXI_INC —— DDR3L AXI4 递增数读写测试

> 开发板：米联客 MLK-F9P-CA05-35T（XC7A35T-2FGG484I）
> 工具：Vivado 2020.2
> 颗粒：GDP1BFLM（兼容模型 `MT41K128M16XX-15E`，x16，2 Gb，1.35 V）
> 关系：`../DDR_AXI` 保留为“AXI4 + MIG 例程 PRBS 自检”分支；本工程是“AXI4 + 自写递增数主设备”分支。

---

## 1. 与 DDR_AXI 的区别

| 项目 | DDR_AXI | DDR_AXI_INC（本工程） |
|---|---|---|
| MIG 用户接口 | AXI4 Slave | AXI4 Slave（相同配置） |
| AXI 主设备 | MIG 自带 `mig_7series_v4_2_axi4_tg` | 自写 `axi_inc_master.v` |
| 写入数据 | PRBS 伪随机数 | **递增数**：128 bit = `{96'b0, beat_index[31:0]}` |
| 读回校验 | 例程内部 PRBS 比对 | **逐拍与期望递增数比较**，错误计数 |
| 测试范围 | 0～16 MB PRBS 随机地址 | 0～0x1FFF（8 KB），每突发 256 B 顺序地址 |
| 结果指示 | `tg_compare_error` | `err_flag / err_cnt`，LED pass/fail |

DDR3L 颗粒、引脚、电平、MIG 的 DDR 侧参数、时钟链全部沿用 `DDR_AXI`。

---

## 2. 目录结构

```
DDR_AXI_INC/
├── rtl/
│   ├── axi_inc_top.v       板级顶层：时钟/复位/MIG/主设备/LED/ILA
│   └── axi_inc_master.v    自写 AXI4 主设备：写递增数、读回比对
├── ip/
│   ├── mig_7series_0.prj   MIG 配置（PortInterface = AXI）
│   ├── clk_wiz_0/          50 MHz -> 200 MHz
│   ├── mig_7series_0/      AXI4 版 MIG
│   └── ila_0/              96 bit 探针，深度 4096
├── xdc/
│   └── axi_inc_top.xdc     仅 sys_clk / sys_rst_n / LED
├── scripts/
│   ├── build_project.tcl   重建工程与 IP
│   ├── run_impl.tcl        综合、实现、生成 bitstream
│   ├── hw_capture_inc.tcl  下载并导出 ILA CSV
│   ├── analyze_ila_inc.py  解析 CSV，核对递增序列
│   └── plot_ila_inc_compare.m  MATLAB 对比写入/读回数据
├── sim/
│   ├── ila_capture.csv     上板抓取的 ILA 数据
│   └── ila_inc_compare.png MATLAB 对比图
├── xpr/
│   ├── ddr_axi_inc.xpr
│   └── ddr_axi_inc.runs/impl_1/axi_inc_top.bit、axi_inc_top.ltx
└── README.md
```

---

## 3. 主设备设计

### 3.1 测试规模与地址

| 项目 | 取值 |
|---|---|
| 每突发拍数 | 16 拍（`AWLEN = 15`） |
| 每轮突发数 | 32 |
| 每轮数据量 | 32 × 16 × 16 B = 8 KB |
| 地址范围 | 0x0000_0000 ～ 0x0000_1FFF |
| 突发首地址 | `burst_idx × 256`，256 B 对齐 |
| 4 KB 边界 | 每突发 256 B，起点 256 B 对齐，不跨 4 KB |

### 3.2 递增数定义

每个 128 bit 写数据为：

```verilog
wdata = {96'b0, 23'b0, wr_beat};   // 低 9 位为全局拍号，0..511
```

读回时期望值为同一序列：

```verilog
expected = {96'b0, 23'b0, rd_beat};
if (m_axi_rdata != expected) err_cnt <= err_cnt + 1;
```

因此 ILA 中 `wdata[15:0]`、`rdata[15:0]` 应依次为 `0,1,2,...,511`，而不是 PRBS。

### 3.3 状态机

```
S_IDLE（等 init_calib_complete）
  → S_WR_AW（AW 握手）
  → S_WR_W（16 拍 W，末拍 WLAST）
  → S_WR_B（等 B 响应）
  → 下一突发 / 32 个突发后
  → S_GAP_W（64 拍空拍）
  → S_RD_AR（AR 握手）
  → S_RD_R（16 拍 R，逐拍比对，末拍 RLAST）
  → 下一突发 / 32 个突发后
  → S_DONE（锁存 done/err）
  → S_GAP_R（64 拍）
  → 下一轮
```

写通道采用“AW 握手 → W 16 拍 → 等 B”的非流水结构，便于在 ILA 中逐段观察；读通道 `RREADY` 在 `S_RD_R` 恒为 1。

### 3.4 LED

| LED | 逻辑 | 含义 |
|---|---|---|
| `led_busy` | `~init_calib_complete` | MIG 校准中 |
| `led_pass` | `done_seen & ~err_flag` | 至少完成一轮且无错误 |
| `led_fail` | `err_flag` | 出现数据/响应错误（锁存） |

---

## 4. ILA 位定义（`probe0[95:0]`）

采样时钟 `ui_clk`（100 MHz），深度 4096（40.96 µs）。

| 位 | 信号 | 说明 |
|---|---|---|
| `[95:80]` | `s_axi_araddr[15:0]` | 读地址低 16 位 |
| `[79:64]` | `s_axi_rdata[15:0]` | 读数据低 16 位 |
| `[63:48]` | `s_axi_wdata[15:0]` | 写数据低 16 位 |
| `[47:32]` | `s_axi_awaddr[15:0]` | 写地址低 16 位 |
| `[31:27]` | `burst_idx[4:0]` | 当前突发序号（0..31） |
| `[26]` | `err_flag` | 错误锁存 |
| `[25]` | `done_seen` | 至少完成一轮 |
| `[24]` | `init_calib_complete` | MIG 校准完成 |
| `[23]` | `aresetn` | AXI 复位（低有效） |
| `[22]` | `s_axi_rlast` | 读突发末拍 |
| `[21]` | `s_axi_wlast` | 写突发末拍 |
| `[20]` | `b_hs` | `bvalid & bready` |
| `[19]` | `r_hs` | `rvalid & rready` |
| `[18]` | `ar_hs` | `arvalid & arready` |
| `[17]` | `aw_hs` | `awvalid & awready` |
| `[16]` | `w_hs` | `wvalid & wready` |
| `[15]` | `s_axi_rvalid` | |
| `[14]` | `s_axi_bvalid` | |
| `[13]` | `s_axi_wvalid` | |
| `[12]` | `s_axi_awvalid` | |
| `[11]` | `s_axi_arvalid` | |
| `[10:7]` | `state_dbg[3:0]` | 0=IDLE,1=WR_AW,2=WR_W,3=WR_B,4=GAP_W,5=RD_AR,6=RD_R,7=GAP_R,8=DONE |
| `[6:3]` | `beat_idx[3:0]` | 突发内拍号 |
| `[2:0]` | 0 | 保留 |

---

## 5. 构建与上板

```bash
# 1) 重建工程与 IP
vivado -mode batch -source scripts/build_project.tcl

# 2) 综合、实现、生成 bit/ltx
vivado -mode batch -source scripts/run_impl.tcl

# 3) 开发板上电、连接 JTAG，下载并抓 ILA
vivado -mode batch -source scripts/hw_capture_inc.tcl

# 4) 解析 CSV
python scripts/analyze_ila_inc.py

# 5) MATLAB 对比写入/读回数据（可选）
matlab -batch "run('scripts/plot_ila_inc_compare.m')"
```

---

## 6. 实测结果

### 6.1 编译与时序

| 项目 | 结果 |
|---|---|
| 综合 / 实现 / bitstream | 成功，0 Error，0 Critical Warning |
| WNS / WHS / WPWS | **+0.960 ns / +0.046 ns / 0.000 ns** |
| bit / ltx | `xpr/ddr_axi_inc.runs/impl_1/axi_inc_top.bit`、`.ltx` |

### 6.2 ILA 抓取（4096 点，40.96 µs）

| 检查项 | 结果 |
|---|---|
| `init_calib_complete` | 1 |
| `done_seen` | 1（窗口内至少完成过一轮） |
| `err_flag` | 0 |
| `aresetn` | 1 |
| AW / W / B 握手 | 64 / 1024 / 64（窗口覆盖约两轮） |
| AR / R 握手 | 57 / 928（含一轮完整读：512 拍） |
| gated WLAST / RLAST | 64 / 58 |
| AW 地址 | `0x0000, 0x0100, 0x0200, 0x0300, …`（每突发 +256 B） |
| W 数据低 16 位 | 存在完整 `0x0000 … 0x01FF` 递增段 |
| R 数据低 16 位 | 存在完整 `0x0000 … 0x01FF` 递增段 |

窗口内可选出**同一轮**的完整写序列与读序列：

- 完整写序列：样本 1166..1854，512 拍，`0x0000..0x01FF`；
- 完整读序列：样本 1946..3319，512 拍，`0x0000..0x01FF`。

分析脚本结论：

```
>>> 递增数 AXI4 读写测试通过：校准完成、完成至少一轮、读回递增序列、无错误
```

### 6.3 同轮对齐方法

窗口长度 40.96 µs，覆盖约两轮测试。MATLAB 不在整个窗口上直接按时间相减，而是：

1. 在 `w_hs` 数据中搜索第一段完整的 `0..511` 递增序列；
2. 在该写序列结束之后，在 `r_hs` 数据中搜索第一段完整的 `0..511` 递增序列；
3. 两段各取 512 拍，逐点比较。

这样比较的是**同一轮的写入与读回**，不受窗口起始位置和前后轮边界影响。

### 6.4 MATLAB 写入/读回对比

`scripts/plot_ila_inc_compare.m` 读取 `sim/ila_capture.csv`，按 6.3 的方法选出同轮 512 拍，并绘制：

- 写入数据与读回数据的递增曲线；
- 读回值减写入值的残差。

运行结果：

```
完整写序列: 样本 1166..1854（512 拍）
完整读序列: 样本 1946..3319（512 拍）
同一轮写/读逐点比较: 512 拍，错配 0 个，最大偏差 0
```

输出图：`sim/ila_inc_compare.png`。

---

## 7. 说明

