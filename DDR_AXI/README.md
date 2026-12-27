# DDR_AXI —— DDR3L AXI4 接口分支工程

> 开发板：米联客 MLK-F9P-CA05-35T（XC7A35T-2FGG484I）
> 工具：Vivado 2020.2
> 颗粒：GDP1BFLM（兼容模型 `MT41K128M16XX-15E`，x16，2Gb，1.35V）
> 关系：与 `../DDR`（Native 接口 + 纯 RTL 递增数读写）并列的分支工程，原工程未改动。
> 配套讲义：`DDR3L_AXI4_教学讲义.md`
> 递增数版本：`../DDR_AXI_INC`（自写 AXI4 主设备，写递增数并逐拍比对；本工程保留 PRBS 例程作对照）

---

## 1. 这个分支做了什么

| 项目 | DDR（Native 主工程） | DDR_AXI（本分支） |
|---|---|---|
| MIG 用户接口 | Native（`app_*`） | **AXI4 Slave**（`s_axi_*`，五通道） |
| 主设备 | 手写纯 RTL：`inc_gen + wr_channel + rd_channel + data_check` | **MIG 自带 AXI4 例程**：`example_top` + `mig_7series_v4_2_axi4_tg` 流量发生器 |
| 数据来源 | 递增数 | PRBS 伪随机数（例程自动生成、写回读比对） |
| 用户数据位宽 | 128 bit | 128 bit（MIG 按 16bit × 4:1 自动匹配） |
| 地址 | `app_addr[27:0]`（16bit 字地址，步长 8） | `s_axi_awaddr/araddr[31:0]`（字节地址） |
| 时钟链 | 50M → clk_wiz → 200M → MIG → ui_clk 100M | 完全相同 |
| DDR 管脚 / XDC | 由 MIG 自动 XDC 管理 | 由 MIG 自动 XDC 管理（未改板、未改引脚） |
| 峰值带宽 | 1.6 GB/s | 1.6 GB/s |

DDR3L 颗粒、引脚、电平、MIG 的 DDR 侧参数全部沿用主工程，唯一变化是
`ip/mig_7series_0.prj` 中：

```xml
<PortInterface>AXI</PortInterface>
```

Vivado 2020.2 对 DDR3 + Verilog 支持该选项，生成后顶层端口例如：

- `s_axi_awaddr[31:0]`、`s_axi_awlen[7:0]`、`s_axi_awid[3:0]`
- `s_axi_wdata[127:0]`、`s_axi_wstrb[15:0]`、`s_axi_wlast`
- `s_axi_bresp[1:0]`、`s_axi_bid[3:0]`
- `s_axi_araddr[31:0]`、`s_axi_arlen[7:0]`、`s_axi_arid[3:0]`
- `s_axi_rdata[127:0]`、`s_axi_rresp[1:0]`、`s_axi_rlast`
- 时钟 `ui_clk`（100 MHz），AXI 复位 `aresetn`（低有效）

原来的 `app_addr / app_cmd / app_wdf_* / app_rd_data*` 端口全部不存在。

---

## 2. 目录结构

```
DDR_AXI/
├── rtl/
│   ├── axi_top.v                     # 板级顶层：时钟/复位/LED/ILA，例化 example_top
│   └── example_design/
│       ├── example_top.v             # MIG 生成的 AXI4 例程顶层（仅新增调试观测端口）
│       └── traffic_gen/              # 例程流量发生器（原样复制，未修改）
│           ├── mig_7series_v4_2_axi4_tg.v
│           ├── mig_7series_v4_2_axi4_wrapper.v
│           ├── mig_7series_v4_2_cmd_prbs_gen_axi.v
│           ├── mig_7series_v4_2_data_gen_chk.v
│           └── mig_7series_v4_2_tg.v
├── ip/
│   ├── mig_7series_0.prj            # MIG 配置（AXI 接口），其余参数与主工程一致
│   ├── clk_wiz_0/                    # 50MHz -> 200MHz
│   ├── mig_7series_0/                # AXI4 版 MIG 生成的 RTL / XDC / 例程
│   └── ila_0/                        # 96bit 探针，深度 2048
├── xdc/
│   └── axi_top.xdc                   # 仅 sys_clk / sys_rst_n / LED；DDR 管脚由 MIG XDC 管
├── scripts/
│   ├── build_project.tcl             # 一键重建工程与全部 IP
│   ├── run_impl.tcl                  # 综合 -> 实现 -> bitstream
│   ├── hw_capture_axi.tcl            # 下载 bit/ltx 并导出 ILA CSV
│   └── analyze_ila_axi.py            # 解析 CSV，统计 AXI 握手/校准/错误
├── sim/
│   └── ila_capture.csv               # 上板抓取后生成（已生成，2048 点，2051 行）
├── xpr/
│   ├── ddr_axi.xpr
│   └── ddr_axi.runs/impl_1/axi_top.bit / axi_top.ltx
└── README.md
```

> 说明：`example_top.v` 由 MIG 生成后复制到 `rtl/example_design/`，相比原版只增加了
> `dbg_clk`、`dbg_bus[95:0]` 两个输出端口和一组 `assign`（把 AXI 握手/状态/低 16 位数据引出给 ILA），
> **流量发生器、地址范围、PRBS 激励与比对逻辑均未改动**。

---

## 3. 例程在做什么

`rtl/example_design/example_top.v` 内部：

1. 例化 AXI4 版 MIG（模块名 `mig_7series_0`），并导出 `init_calib_complete`；
2. 例化 `mig_7series_v4_2_axi4_tg` 作为 **AXI4 主设备**，对 MIG 的 `s_axi_*` 发读写事务；
3. 默认地址范围 `BEGIN_ADDRESS=0x0000_0000` ~ `END_ADDRESS=0x00FF_FFFF`（16 MB 字节地址，远小于 256 MB 容量）；
4. 写 PRBS 数据 → 读回 → 自动比对；`tg_compare_error = cmd_err | data_msmatch_err | write_err | read_err`，错误标志在复位前保持锁存；
5. 跑完整段地址后 `test_cmptd` 产生脉冲并自动开始下一轮。

板级顶层 `axi_top.v` 的 LED：

| LED | 管脚 | 逻辑 | 含义 |
|---|---|---|---|
| `led_busy` | E22 | `~init_calib_complete` | 亮 = MIG 正在初始化/校准 |
| `led_pass` | E21 | `init_calib_complete & ~tg_compare_error` | 亮 = 校准完成且例程未报错 |
| `led_fail` | D21 | `tg_compare_error` | 亮 = 例程自检报错（锁存） |

> `led_pass` 只表示“到目前为止没有报错”；例程在板子上是连续运行的。

---

## 4. ILA 探针 `probe0[95:0]` 位定义

采样时钟为 `ui_clk`（100 MHz），深度 2048，对应约 20.48 µs 窗口。

| 位 | 信号 | 说明 |
|---|---|---|
| `[95:80]` | `s_axi_araddr[15:0]` | 读地址低 16 位（字节地址） |
| `[79:64]` | `s_axi_rdata[15:0]` | 读数据低 16 位 |
| `[63:48]` | `s_axi_wdata[15:0]` | 写数据低 16 位 |
| `[47:32]` | `s_axi_awaddr[15:0]` | 写地址低 16 位（字节地址） |
| `[31:27]` | 0 | 保留 |
| `[26]` | `aresetn` | AXI 低有效复位 |
| `[25]` | `ui_clk_sync_rst` | MIG 输出高有效复位 |
| `[24]` | `mmcm_locked` | MIG 内部 MMCM 锁定 |
| `[23]` | `read_err` | 读错误 |
| `[22]` | `write_err` | 写错误 |
| `[21]` | `data_msmatch_err` | 数据比对错误 |
| `[20]` | `cmd_err` | 命令错误 |
| `[19]` | `s_axi_rlast` | 读突发最后一拍 |
| `[18]` | `s_axi_wlast` | 写突发最后一拍 |
| `[17]` | `r_hs` | `rvalid & rready` |
| `[16]` | `s_axi_rready` | |
| `[15]` | `s_axi_rvalid` | |
| `[14]` | `ar_hs` | `arvalid & arready` |
| `[13]` | `s_axi_arready` | |
| `[12]` | `s_axi_arvalid` | |
| `[11]` | `b_hs` | `bvalid & bready` |
| `[10]` | `s_axi_bready` | |
| `[9]` | `s_axi_bvalid` | |
| `[8]` | `w_hs` | `wvalid & wready` |
| `[7]` | `s_axi_wready` | |
| `[6]` | `s_axi_wvalid` | |
| `[5]` | `aw_hs` | `awvalid & awready` |
| `[4]` | `s_axi_awready` | |
| `[3]` | `s_axi_awvalid` | |
| `[2]` | `test_cmptd` | 例程整段测试完成脉冲 |
| `[1]` | `tg_compare_error` | 例程自检总错误 |
| `[0]` | `init_calib_complete` | MIG 校准完成 |

---

## 5. 重建与上板

```bash
# 1) 重建工程（会重新生成 clk_wiz_0 / mig_7series_0 / ila_0）
vivado -mode batch -source scripts/build_project.tcl

# 2) 综合、实现、生成 bit/ltx
vivado -mode batch -source scripts/run_impl.tcl

# 3) 连接开发板并上电后，下载并抓 ILA，导出 sim/ila_capture.csv
vivado -mode batch -source scripts/hw_capture_axi.tcl

# 4) 解析 CSV
python scripts/analyze_ila_axi.py
```

`analyze_ila_axi.py` 会输出：校准是否完成、错误标志、五个通道的握手次数、地址/数据样本，并给出
“上板 AXI4 读写通路通过”的判定。

---

## 6. 当前完成状态

| 项目 | 状态 |
|---|---|
| MIG AXI4 配置生成（`PortInterface=AXI`） | 已完成，生成 `s_axi_*` 端口、无 `app_*` 端口 |
| 例程集成 + 调试总线 / ILA 接入 | 已完成 |
| 综合、实现、bitstream | **成功**（0 Error，0 Critical Warning） |
| 时序 | **满足**：WNS = +0.960 ns，WHS = +0.053 ns，WPWS = 0.000 ns（无失败端点） |
| bit / ltx | `xpr/ddr_axi.runs/impl_1/axi_top.bit`、`axi_top.ltx` 已生成 |
| 上板下载与 ILA 抓取 | **已完成**：ILA `FULL`，2048 点；`init_calib_complete=1`、`mmcm_locked=1`、`aresetn=1`；四个 `*_err` 全 0、`tg_compare_error=0`；窗口内握手 AW=8、W=1513、B=9、AR=2、R=55，9 笔写突发均以 WLAST 结束并在 2 拍后收到 B |
| CSV 分析 | **已通过**：`python scripts/analyze_ila_axi.py` 判定“上板 AXI4 读写通路通过” |

### 上板实测结果

- `init_calib_complete = 1`，`led_busy` 灭；
- `tg_compare_error = 0`（`cmd_err/data_msmatch_err/write_err/read_err` 全 0），`led_fail` 灭、`led_pass` 亮；
- ILA 窗口内 `aw_hs=8 / w_hs=1513 / b_hs=9 / ar_hs=2 / r_hs=55`；
- 每个写突发以 WLAST 结束，B 响应恒在 WLAST 后 2 拍；PRBS 突发长度实测 39～253 拍；
- `test_cmptd` 在 20.48 µs 窗口内未出现属正常（整段 16 MB 一轮远长于窗口，不代表失败）；
- 窗口内写方向有效带宽约 1.18 GB/s（1513×16 B ÷ 20.48 µs，约峰值 73.9%）。
