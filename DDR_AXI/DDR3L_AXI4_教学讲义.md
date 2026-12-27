# DDR3L AXI4 接口读写测试工程讲义

**适用对象**：已学完《DDR3L SDRAM 读写测试工程讲义》（Native 主工程）或具备同等基础的本科生
**配套工程**：`D:\class\code_memory\DDR_AXI`（分支工程，原 `DDR` 主工程未改动）
**硬件平台**：米联客 MLK-F9P-CA05-35T 核心板（XC7A35T-2FGG484I）
**存储器**：GigaDevice GDP1BFLM-CB DDR3L SDRAM（x16，2 Gb，1.35 V）
**开发工具**：Vivado 2020.2
**前置阅读**：`DDR/DDR3L_教学讲义.md` 第 2～4 章（数据手册、参数清单、原理图）
**主要参考资料**：
- ARM AMBA AXI4 协议规范（IHI 0022E）
- Xilinx UG586《7 Series FPGAs Memory Interface Solutions》
- `DDR/DDR3L_教学讲义.md`（DDR3L 颗粒、引脚、MIG 的 DDR 侧配置来源）

---

## 目录

| 章 | 标题 | 核心问题 |
|---|---|---|
| 1 | 绪论 | 这个分支做什么，和 Native 工程什么关系 |
| 2 | AXI4 协议基础 | 五通道、握手、突发、地址，协议怎么规定 |
| 3 | AXI4 接口需要关注的参数 | 32 位地址、128 位数据、8 位长度……从哪来 |
| 4 | MIG 配置为 AXI4 接口 | 每一项怎么填、为什么、填错会怎样 |
| 5 | AXI4 主设备：例程流量发生器剖析 | 例程如何产生写/读/比对，PRBS 是什么 |
| 6 | 板级顶层、时钟复位与 ILA | 时钟链、复位链、探针位定义 |
| 7 | 上板验证与性能分析 | 实测数据怎么读，带宽是多少 |
| 8 | 调试注意事项 | 常见故障、误区与排查顺序 |
| 附录 | 课时安排、思考题、命令速查、速查卡 | — |

---

# 第 1 章 绪论

## 1.1 工程目标

在**不更换 DDR3L 颗粒、不修改引脚、不修改 MIG 的 DDR 侧参数**的前提下，把 MIG 的用户侧接口从 Native 切换为 **AXI4 Slave**，并用 MIG 自带的 AXI4 例程（流量发生器）完成：

1. 向 DDR3L 写入 PRBS 伪随机数据；
2. 读回并自动逐拍比对；
3. 通过 ILA 观测 AXI 五个通道的握手与错误标志；
4. 判定 AXI4 读写通路是否正确、带宽处于什么水平。

与 Native 工程的核心区别一句话概括：

> Native 工程是**我们自己写纯 RTL 主设备**去适配 MIG 的专用接口；
> AXI4 分支是**MIG 提供标准 AXI4 从接口，主设备直接使用官方例程**。

## 1.2 为什么要从 Native 走到 AXI4

| 对比项 | Native（主工程） | AXI4（本分支） |
|---|---|---|
| 接口性质 | Xilinx MIG 专用接口 | 行业标准总线协议 |
| 用户数据位宽 | 128 bit | 128 bit |
| 地址语义 | 16 bit 字地址 `app_addr[27:0]`，步长 8 | **字节地址** `s_axi_awaddr/araddr[31:0]` |
| 每笔传输粒度 | 固定 BL8，即 16 字节 | 一次突发 1～256 拍，每拍 16 字节 |
| 控制信号 | `app_en/app_rdy/app_wdf_rdy` 等少量握手 | AW/W/B/AR/R 五通道、VALID/READY 成对握手 |
| 典型搭配 | 教学、手写状态机 | MicroBlaze、DMA、AXI Interconnect 等标准主设备 |
| 调试难度 | 低，信号少 | 中，需理解五通道与突发规则 |

**结论**：Native 适合“从零看懂 DDR 读写”；AXI4 适合“把 DDR 接入标准 SoC 数据通路”。两者最终都进同一个内存控制器和 PHY，硬件侧完全一致。

## 1.3 沿用的硬件与 DDR 侧参数

这些内容与主工程完全相同，推导过程见《DDR3L SDRAM 读写测试工程讲义》第 2～5 章：

| 项目 | 取值 | 来源 |
|---|---|---|
| FPGA | `xc7a35tfgg484-2` | 核心板丝印 |
| MIG 器件模型 | `MT41K128M16XX-15E` | 手册 2.2 兼容型号 |
| DDR3L 位宽 / 容量 | x16 / 2 Gb（256 MB） | 手册容量表、原理图只贴 U11 |
| 行 / 列 / Bank | 14 / 10 / 3 | 手册 1.1 地址表 |
| 电压 | 1.35 V（VDD/VDDQ/VCCAUX） | 型号中的 `L` |
| DDR 时钟周期 | 2500 ps → 400 MHz | 手册速度档 |
| CL / CWL | 6 / 5 | 手册 Table 11-2 |
| 板级主时钟 | 50 MHz（H4） | 原理图 |
| 系统时钟输入 | 200 MHz | 50 MHz 经 `clk_wiz_0` 倍频 |
| 用户时钟 `ui_clk` | 100 MHz | MIG 4:1 PHY Ratio |
| 用户数据位宽 | 128 bit | 16 bit × BL8 |
| 物理/用户峰值带宽 | 1.6 GB/s | 400 M×2×16 bit = 100 M×128 bit |

## 1.4 技术路线

```mermaid
flowchart LR
    A["第 1 章 明确目标<br/>与 Native 的关系"] --> B["第 2 章 学 AXI4 协议<br/>五通道与突发"]
    B --> C["第 3 章 认识 AXI 侧参数<br/>位宽/地址/长度"]
    C --> D["第 4 章 配置 MIG<br/>PortInterface = AXI"]
    D --> E["第 5 章 读懂例程<br/>流量发生器与 PRBS"]
    E --> F["第 6 章 顶层集成<br/>时钟/复位/ILA"]
    F --> G["第 7 章 上板验证<br/>握手计数与带宽"]
    G --> H["第 8 章 调试方法<br/>故障速查"]
```

## 1.5 工程目录结构

```
DDR_AXI/
├── rtl/
│   ├── axi_top.v                     板级顶层：时钟、复位、LED、ILA
│   └── example_design/
│       ├── example_top.v             MIG 生成的 AXI4 例程顶层（仅新增调试输出端口）
│       └── traffic_gen/              AXI4 流量发生器（原样复制，未修改）
│           ├── mig_7series_v4_2_axi4_tg.v
│           ├── mig_7series_v4_2_axi4_wrapper.v
│           ├── mig_7series_v4_2_cmd_prbs_gen_axi.v
│           ├── mig_7series_v4_2_data_gen_chk.v
│           └── mig_7series_v4_2_tg.v
├── ip/
│   ├── mig_7series_0.prj             MIG 配置（PortInterface = AXI）
│   ├── clk_wiz_0/                    50 MHz → 200 MHz
│   ├── mig_7series_0/                AXI4 版 MIG 生成的 RTL / XDC / 例程
│   └── ila_0/                        96 bit 探针，深度 2048
├── xdc/
│   └── axi_top.xdc                   仅 sys_clk、sys_rst_n、LED；DDR 引脚由 MIG XDC 管
├── scripts/
│   ├── build_project.tcl             一键重建工程与全部 IP
│   ├── run_impl.tcl                  综合、实现、生成 bitstream
│   ├── hw_capture_axi.tcl            下载 bit/ltx 并导出 ILA CSV
│   └── analyze_ila_axi.py            解析 CSV，统计握手、校准与错误
├── sim/
│   └── ila_capture.csv               上板抓取后的 ILA 数据
├── xpr/
│   ├── ddr_axi.xpr
│   └── ddr_axi.runs/impl_1/axi_top.bit、axi_top.ltx
└── README.md
```

## 1.6 与 Native 工程的文件级差异

| 文件/对象 | Native 主工程 | AXI4 分支 |
|---|---|---|
| MIG 配置 | `PortInterface=NATIVE` | `PortInterface=AXI` |
| MIG 生成端口 | `app_addr/app_cmd/app_wdf_*/app_rd_*` | `s_axi_*` 五通道 |
| 用户顶层主设备 | `inc_gen + wr_channel + rd_channel + data_check` | `example_top` 内 `mig_7series_v4_2_axi4_tg` |
| 测试数据 | 32 位递增数（扩展到 128 bit） | PRBS 伪随机数，自动生成与比对 |
| 顶层 `axi_top.v` / `ddr3_top.v` | 自己组织读写状态机 | 只做时钟、复位、LED、ILA，把 AXI 事务交给例程 |
| DDR 管脚约束 | MIG 自动 XDC | 完全沿用 |
| 时钟链与复位链 | 50→200→ui_clk 100 MHz | 完全相同 |
| XDC 约束文件 | `ddr3.xdc` | `axi_top.xdc`（内容等价，文件名不同） |

---

# 第 2 章 AXI4 协议基础

> AXI4 协议是本分支的“数据手册”。不理解五通道和突发规则，后面的 MIG 端口和 ILA 波形都看不懂。

## 2.1 五通道模型

AXI4 把一次读写拆成**地址、数据、响应**三个环节，由 **5 个独立通道** 承载。本工程中，主设备是流量发生器（Master），从设备是 MIG（Slave）。

```mermaid
flowchart LR
    M["AXI4 主设备<br/>mig_7series_v4_2_axi4_tg"]
    S["AXI4 从设备<br/>MIG mig_7series_0"]
    M -->|"AW：写地址 + AWLEN"| S
    M -->|"W：写数据（AWLEN+1 拍，末拍 WLAST）"| S
    S -->|"B：写响应（BRESP / BID）"| M
    M -->|"AR：读地址 + ARLEN"| S
    S -->|"R：读数据（ARLEN+1 拍，末拍 RLAST）"| M
```

| 通道 | 方向（主→从） | 本工程关键信号 | 作用 |
|---|---|---|---|
| AW（Write Address） | 主 → 从 | `awaddr[31:0]`、`awlen[7:0]`、`awsize[2:0]`、`awburst[1:0]`、`awid[3:0]`、`awvalid/awready` | 告诉从设备“往哪写、写多长” |
| W（Write Data） | 主 → 从 | `wdata[127:0]`、`wstrb[15:0]`、`wlast`、`wvalid/wready` | 真正搬运写数据 |
| B（Write Response） | 从 → 主 | `bresp[1:0]`、`bid[3:0]`、`bvalid/bready` | 告诉主设备“这笔写完成了” |
| AR（Read Address） | 主 → 从 | `araddr[31:0]`、`arlen[7:0]`、`arsize[2:0]`、`arburst[1:0]`、`arid[3:0]`、`arvalid/arready` | 告诉从设备“从哪读、读多长” |
| R（Read Data） | 从 → 主 | `rdata[127:0]`、`rresp[1:0]`、`rlast`、`rid[3:0]`、`rvalid/rready` | 返回读数据与读响应 |

**一句话记忆**：写地址和写数据是同向的两条独立通道（可以不同拍到达），写响应和读数据是反向通道；读没有单独的读响应通道，响应 `rresp` 与数据一起在 R 通道返回。

## 2.2 握手规则：VALID / READY

每个通道都有一对 `VALID`（发起方：数据有效）与 `READY`（接收方：我能接收）。**时钟上升沿采样到 `VALID && READY` 同时为 1，才算完成一次传输（handshake）**。

三条必须记住的规则：

1. **VALID 不能等 READY**：发起方一旦把 VALID 拉高，就必须保持地址/数据/控制信号稳定，直到 READY 有效完成握手；否则可能死锁。
2. **READY 可以等 VALID**：接收方可以先看 VALID 再决定是否给 READY，也可以一直给 READY。
3. **握手必须同拍**：`VALID=1` 而 `READY=0` 只是“等待”而不是传输；统计传输次数一定要用 `valid & ready`，不要只看 valid。

本工程 ILA 里专门把 `aw_hs/w_hs/b_hs/ar_hs/r_hs` 五个组合握手信号引出（各通道 `valid & ready`），就是为了避免把“等待拍”误数成“传输拍”。

> 常见错误：认为“AW 发出去了就会自动跟 W”。实际上 AW 和 W 是完全独立的两条通道，主设备可以先发 AW 再发 W，也可以同一拍发；从设备也可以先接受 W 再接受 AW（多数实现按 AW→W 顺序，但协议允许解耦）。

## 2.3 突发传输：一次地址、多拍数据

AXI4 的最高效特性是 **burst（突发）**：一个地址字段带出一串数据。

- `awlen/arlen` 为 8 位，`0` 表示 1 拍，`255` 表示 256 拍。**实际拍数 = len + 1**。
- 末拍由 `wlast`（写）/ `rlast`（读）标记；从设备必须看到 `wlast` 才知道这一笔写完。
- `awsize/arsize` 表示每拍字节数的对数：本工程 128 bit 数据总线，满载一拍 16 字节，`size = 3'b100`（2⁴=16）。
- `awburst/arburst`：`2'b01` 为 INCR（地址递增），本工程使用 INCR；另有 FIXED、WRAP。
- `wstrb[15:0]`：每个字节一位写使能，全 1 表示 16 字节全写（本工程 `NBURST_SUPPORT=0`，始终全写）。
- **4 KB 边界规则**：AXI4 规定单次突发不得跨越 4 KB 地址边界（地址高 20 位在突发过程中不能变化）。本工程 256 拍 × 16 B = 4096 B 正好 4 KB，因此 **只要起点 4 KB 对齐，最长 256 拍就刚好填满一页**；起点不对齐时必须把长度截短到边界。

```mermaid
sequenceDiagram
    participant TG as 主设备（TG）
    participant MIG as 从设备（MIG）
    TG->>MIG: AW：awaddr/awlen/awsize/awburst，awvalid & awready 握手
    loop 共 awlen+1 拍
        TG->>MIG: W：wdata/wstrb，wvalid & wready 握手
        Note over TG: 最后一拍同时置 wlast=1
    end
    Note over MIG: 收齐 WLAST 后写入 DDR
    MIG-->>TG: B：bresp/bid，bvalid & bready 握手
```

**为什么 AW 少、W 多？** 一个 AW 携带 `awlen`，后面可以合法跟随最多 256 拍 W。所以看到“AW=8、W=1513”时，第一反应应该是：每次突发平均约 189 拍，而不是通道卡住。

## 2.4 写事务完整流程

1. **地址阶段**：主设备在 AW 通道给出 `awaddr`（字节地址）、`awlen`、`awsize`、`awburst`、`awid`；`awvalid & awready` 握手表示从设备接受了这笔写地址。
2. **数据阶段**：主设备在 W 通道逐拍发送 `wdata`，共 `awlen+1` 拍，最后一拍 `wlast=1`。数据可以晚于 AW 若干拍到达，中间允许 `wready=0` 反压。
3. **响应阶段**：从设备收齐数据并写入完成后，在 B 通道给 `bvalid=1`，主设备用 `bready=1` 接收。
4. **写完成判定**：**必须看到 B 通道握手，这笔写才算完成**。只看到 `wlast` 握手不能说明数据已经写进 DDR。

## 2.5 读事务完整流程

1. **地址阶段**：AR 通道发出 `araddr/arlen/arsize/arburst/arid`，握手即接受读请求。
2. **数据阶段**：从设备在 R 通道返回 `arlen+1` 拍 `rdata`，最后一拍 `rlast=1`。主设备可以用 `rready` 反压（这与 Native 接口没有反压不同）。
3. **多笔在途**：AXI4 允许主设备连续发多个 AR（使用不同 `arid`），从设备可以按序或乱序返回 R（乱序用 ID 匹配）。本工程实测窗口末尾就出现了连续两个 AR、R 数据仍在返回的现象，说明读通道允许多笔在途。

## 2.6 地址语义：AXI 的字节地址 vs Native 的字地址

这是从 Native 切到 AXI 最容易出错的一点：

| 项目 | Native | AXI4 |
|---|---|---|
| 地址单位 | **16 bit 字地址**（一个 DDR 数据字） | **字节地址** |
| 写入 1 拍数据移动多少地址 | 8（BL8 = 8 个字 = 16 B） | 16（128 bit = 16 B） |
| 例子：写第 0 个 16 字节块 | `app_addr = 0` | `awaddr = 0x0000_0000` |
| 例子：写第 1 个 16 字节块 | `app_addr = 8` | `awaddr = 0x0000_0010` |
| 对齐要求 | 低 3 位为 0 | 低 4 位为 0（16 B 对齐） |

换算关系：`AXI 字节地址 = Native app_addr × 2`，且对 128 bit 突发起点要求 16 字节对齐（低 4 位为 0）。

## 2.7 AXI4 与 AXI4-Lite 的区别（防混淆）

| 项目 | AXI4（本工程） | AXI4-Lite |
|---|---|---|
| 突发 | 支持，1～256 拍 | 不支持，每次 1 拍 |
| 数据位宽 | 32～1024 bit，本工程 128 bit | 32/64 bit |
| 用途 | 高带宽存储、DMA 数据通道 | 寄存器配置、低速外设控制 |
| MIG 是否提供 | **是**（唯一可选的标准总线接口） | 否 |

教学提示：MIG 7 Series 的用户接口只有 **Native** 和 **AXI4** 两种选项；没有 AXI4-Lite、Avalon-MM 等。若系统要配置寄存器，需要自己在 AXI4 之上或用 AXI4-Lite-to-AXI4 桥接。

## 2.8 AXI4 的代价

- **逻辑更多**：五通道状态机、突发计数、ID 管理，代码量远大于 Native 的几个握手信号。
- **延迟更高**：AW→W→B 的握手往返、AXI 转 Native 的协议转换都会引入额外周期。
- **调试更抽象**：出问题要在五个通道里定位是地址没发、数据没对齐、还是 B 没回。

但它换来的是**通用性**：同一个 MIG，换掉主设备即可接入 MicroBlaze、DMA 或 AXI Interconnect，不用重新设计存储接口。

---

# 第 3 章 AXI4 接口需要关注的参数

## 3.1 AXI 侧端口参数清单

Vivado 2020.2 为当前配置生成的 MIG 顶层端口如下（摘自 `ip/mig_7series_0/mig_7series_0/mig_7series_0.v`）：

| 参数 / 信号 | 位宽 | 取值 | 说明 |
|---|---|---|---|
| `C_S_AXI_DATA_WIDTH`（wdata/rdata） | 128 | 128 bit | 与 DDR3L 侧 4:1 匹配 |
| `C_S_AXI_ADDR_WIDTH`（awaddr/araddr） | 32 | 32 bit | 字节地址 |
| `C_S_AXI_ID_WIDTH`（awid/arid/bid/rid） | 4 | 4 bit | 最多 16 个事务 ID |
| `awlen/arlen` | 8 | 0～255 | 突发拍数 = len+1 |
| `awsize/arsize` | 3 | 3'b100 | 每拍 16 字节 |
| `awburst/arburst` | 2 | 2'b01 | INCR 递增突发 |
| `wstrb` | 16 | 16'hFFFF | 16 个字节全写 |
| `wlast/rlast` | 1 | — | 突发最后一拍 |
| `bresp/rresp` | 2 | OKAY=2'b00 | 响应状态 |
| `awlock/arlock` | 1 | 0 | 普通访问 |
| `awcache/arcache` | 4 | 0 | 不参与缓存 |
| `awprot/arprot` | 3 | 0 | 普通保护属性 |
| `awqos/arqos` | 4 | 0 | 例程固定接 0 |
| 时钟 | 1 | `ui_clk` 100 MHz | 与 MIG 用户侧同源 |
| 复位 | 1 | `aresetn` 低有效 | 与 Native 的复位命名/极性不同 |

## 3.2 这些数值从哪来

这部分参数不是随便填的，而是由**DDR 侧参数 + AXI 协议规则**共同决定：

1. **数据位宽 128 bit**：DDR3L 是 x16，BL8 一次突发 8×16 bit = 128 bit；MIG PHY 采用 4:1 比率，`ui_clk` 一个周期恰好容纳一次 BL8 突发的 8 拍数据，所以用户侧时钟 = 400 MHz ÷ 4 = 100 MHz、用户侧位宽 = 16 bit × 8 = 128 bit。AXI 侧把 `C_S_AXI_DATA_WIDTH` 配成与用户侧同宽（例程注释允许 32/64/128/256，但要求不超过 `APP_DATA_WIDTH`，本工程最多取 128）；取 128 bit 时一拍就是 16 B，逻辑最简。
2. **地址位宽 32 bit**：AXI 标准地址 32 位，可寻址 4 GB；MIG 只用低 28 位对应 2 Gb = 256 MB，超出的高位无效。
3. **ID 宽 4 bit**：MIG 默认参数，足够区分例程中在途事务即可。
4. **len 宽 8 bit**：协议固定 8 位，最大 256 拍；与 128 bit 数据宽度组合，正好 256×16 B = 4 KB。
5. **每拍 16 字节、地址 16 B 对齐**：128 bit = 16 B，所以突发首地址低 4 位必须为 0；例程用 `prbs_addr & 32'hFFFF_FFF0` 强制对齐。
6. **复位低有效 `aresetn`**：AXI 协议统一规定复位为低有效；MIG 的 Native 侧用的是 `ui_clk_sync_rst`（高有效），两者极性不同。

## 3.3 关键派生量

| 量 | 计算 | 结果 |
|---|---|---|
| 每拍数据量 | 128 bit ÷ 8 | 16 B |
| 用户接口峰值带宽 | 100 MHz × 16 B | **1.6 GB/s** |
| 物理侧峰值带宽 | 400 MHz × 2（双沿）× 2 B | **1.6 GB/s** |
| 最大突发长度 | (255 + 1) × 16 B | 4 KB（4096 B） |
| 最小突发长度 | (0 + 1) × 16 B | 16 B |
| 可寻址容量 | 2²⁸ B | 256 MB |
| 地址对齐 | `addr[3:0] == 0` | 16 B 对齐 |

> 注意：1.6 GB/s 是“用户侧端口理论峰值”。DDR3L 物理总线是读写共享的，实际同时读写总吞吐不会超过 1.6 GB/s，还会被刷新、行切换、换向（tWTR/tRTW）等消耗。

## 3.4 与 Native 参数对照

| 对比项 | Native | AXI4 |
|---|---|---|
| 地址宽度与单位 | `app_addr[27:0]`，16 bit 字 | `awaddr/araddr[31:0]`，字节 |
| 地址步进 | 8 字 = 16 B | 16 字节 |
| 一次事务长度 | 固定 8 拍（BL8） | 1～256 拍可变 |
| 数据宽度 | 128 bit | 128 bit |
| 写完成标志 | 最后一个 `app_wdf_wren` 握手 | B 通道握手 |
| 读数据有效 | `app_rd_data_valid` | `rvalid & rready` + `rlast` |
| 复位 | 内部 `ui_clk_sync_rst` 高有效 | 外部 `aresetn` 低有效 |

---

# 第 4 章 MIG 配置为 AXI4 接口

## 4.1 配置入口

与 Native 工程使用同一个 `.prj` 文件（`ip/mig_7series_0.prj`），只有一处关键差异：

```xml
<PortInterface>AXI</PortInterface>
```

- **GUI 方式**：Vivado 中双击 `mig_7series_0` → **Controller Options** 页 → 勾选 **AXI4 Interface** → Generate。
- **脚本方式**：保持 `set_property CONFIG.XML_INPUT_FILE $mig_prj [get_ips mig_7series_0]` 不变，只改 `.prj` 文件；`build_project.tcl` 会自动按新配置生成。

Vivado 2020.2 的实际限制：AXI4 选项只对 **DDR3/DDR2** 且 **Verilog** 目标语言开放；QDRII+、RLDRAM 没有该选项。本项目是 DDR3_SDRAM + Verilog，满足条件。

## 4.2 配置项逐项说明

设计原则不变：**每一项配置都要能回答“依据来自哪里”**。下表中“依据”分三类：
- **手册**：DDR3L 数据手册或板级原理图决定；
- **协议**：AXI4 规范固定；
- **设计选择**：工程师根据带宽/资源做的取舍。

### 4.2.1 项目级（Project Options）

| 配置项 | 取值 | 依据 | 为什么这么配 / 填错后果 |
|---|---|---|---|
| Target FPGA | `xc7a35t-fgg484/-2` | 芯片丝印 | 器件/封装/速度等级必须匹配；填错会导致引脚或时序模型错误 |
| Memory Device | `DDR3_SDRAM/Components/MT41K128M16XX-15E` | 手册 2.2 兼容型号 | 用 MIG 内置器件库的时序模板；错选会算错行列数与时序 |
| Memory Voltage / VccAuxIO | 1.35 V | 型号中的 `L`、原理图 | DDR3L 必须选 1.35 V；选 1.5 V 会导致电平/时序不匹配 |
| Data Width | 16 | 原理图只贴 U11 单颗 x16 | 决定 `dq[15:0]` 与 DQS 对数；选 32 会多出未贴片的 U12 引脚 |
| Data Mask | 1 | 封装与原理图 | 生成 `dm[1:0]`；关闭后无法字节屏蔽 |
| **Port Interface** | **AXI** | **AXI4 协议学习目标** | 本分支唯一改动的接口项；保持 NATIVE 则生成 `app_*` 端口 |
| SysResetPolarity | ACTIVE LOW | MIG 约定 | 释放复位需 `sys_rst=1`；填反会导致 `ui_clk` 停摆 |

### 4.2.2 时钟（Clocking）

| 配置项 | 取值 | 依据 | 说明 / 填错后果 |
|---|---|---|---|
| Input Clock Frequency | 200 MHz | 板级 50 MHz + `clk_wiz_0` 倍频 | 必须与实际输入一致；不一致会导致 MIG 内部 MMCM 失锁 |
| Time Period (tCK) | 2500 ps | 手册速度档（400 MHz） | 决定 DDR 工作频率、CL/CWL 合法性 |
| PHY Ratio | 4:1 | 设计选择 | 决定 `ui_clk` = 100 MHz、用户侧 128 bit；改 2:1 则用户时钟 200 MHz、位宽 64 bit，AXI 位宽也会跟着变 |
| System Clock | No Buffer | 板级 | 输入时钟已由 `clk_wiz_0` 经过 BUFG 驱动，不需要 MIG 再加缓冲 |
| Reference Clock | Use System Clock | 板级 | 不单独引出 `clk_ref_i`；改 External 会多出参考时钟端口 |
| MMCM VCO | 800 MHz | 由输入 200 MHz 与内部倍频参数推导 | 工具自动计算，保证 VCO 工作范围与分频比合法 |
| PHY Ratio 与 AXI 位宽联动 | 4:1 → 128 bit | MIG 自动派生 | 不是 AXI 页可随意改的独立参数 |

### 4.2.3 控制器（Controller Options）

| 配置项 | 取值 | 依据 | 说明 |
|---|---|---|---|
| Memory Device / 位宽 / 行列 Bank | 同上 | 手册 1.1 | 与 Native 完全一致 |
| Memory Address Mapping | `BANK_ROW_COLUMN` | 设计选择 | 用户地址到 Bank/Row/Col 的映射顺序；例程并不关心具体顺序，只要地址在范围内 |
| AXI4 Interface | 勾选 | 本分支目标 | 生成 `s_axi_*` 五通道，取代 `app_*` |
| AXI Data Width | 128 bit | 与用户侧 128 bit 等宽 | 可选 32/64/128（受 `APP_DATA_WIDTH=128` 上限约束）；取 128 时一拍 16 B，无需内部位宽转换；取窄位宽会引入转换逻辑并需同步改例程参数 |
| AXI Address Width | 32 bit | 协议/工具 | 字节地址；实际只用低 28 位 |
| AXI ID Width | 4 bit | 工具默认 | 例程中写 ID 用 4 位计数器 |
| Narrow Burst Support | 关闭（例程 `C_AXI_NBURST_TEST=0`） | 例程默认 | `wstrb` 恒为全 1、每拍 16 B 满载；开启窄突发会增加转换逻辑 |
| Ordering / ECC / 其他 | Normal / 关闭 | 沿用 Native | 与 AXI 切换无关 |

> **不建议在 AXI 接口下改的东西**：Data Width、PHY Ratio、内存地址映射这些会派生到 AXI 端口位宽或事务地址行为，一旦改动，例程的 `C_S_AXI_*` 参数和 MIG 生成的端口就对不上。教学分支保持“只改一个字段、其余不动”最稳妥。

### 4.2.4 模式寄存器与时序（Memory Options）

这些与 Native 工程**完全相同**，不需要因为改用 AXI4 而修改：

| 类别 | 配置项 | 取值 |
|---|---|---|
| 突发 | Burst Length / Burst Type | BL8 / Sequential |
| 时序 | CL / CWL | 6 / 5 |
| 驱动与端接 | Output Drive / RTT | RZQ/7 / RZQ/4 |
| 刷新 | tRFC / tREFI | 260 ns / 7.8 µs |
| 其他时序 | tRCD / tRP / tRAS / tFAW / tRRD / tWTR / tWTP | 按手册表填入 |

为什么不用改：AXI4 只是**用户侧接口协议**，DDR 颗粒看到的仍然是一次次 BL8 读写命令，物理侧时序、刷新、模式寄存器与 Native 完全相同。每一参数的详细出处见《DDR3L 读写测试工程讲义》5.4 节。

### 4.2.5 引脚分配（Pin Selection）

沿用 Native 工程的 MIG `.prj` 引脚表，**无需重新选引脚**。生成后 MIG 自动产出 `user_design/constraints/mig_7series_0.xdc`，包含全部 DDR3L 管脚与 `SSTL135` 电平。用户 XDC 中**禁止**再写 DDR 管脚，否则会出现 `IOSTDTYPE-1` / `BIVC-1` 之类的 DRC 冲突。

## 4.3 生成后的 AXI 端口清单

| 通道 | 端口 | 位宽 | 说明 |
|---|---|---|---|
| 全局 | `sys_clk_i` | 1 | 200 MHz 系统时钟 |
| 全局 | `sys_rst` | 1 | 低有效复位（释放为 1） |
| 全局 | `ui_clk` | 1 | 100 MHz 用户时钟 |
| 全局 | `ui_clk_sync_rst` | 1 | 高有效用户复位 |
| 全局 | `mmcm_locked` | 1 | MMCM 锁定 |
| 全局 | `init_calib_complete` | 1 | 校准完成 |
| AW | `s_axi_awid[3:0]`、`s_axi_awaddr[31:0]`、`s_axi_awlen[7:0]`、`s_axi_awsize[2:0]`、`s_axi_awburst[1:0]`、`s_axi_awlock[0:0]`、`s_axi_awcache[3:0]`、`s_axi_awprot[2:0]`、`s_axi_awqos[3:0]`、`s_axi_awvalid/awready` | 同左 | 写地址 |
| W | `s_axi_wdata[127:0]`、`s_axi_wstrb[15:0]`、`s_axi_wlast`、`s_axi_wvalid/wready` | 同左 | 写数据 |
| B | `s_axi_bid[3:0]`、`s_axi_bresp[1:0]`、`s_axi_bvalid/bready` | 同左 | 写响应 |
| AR | `s_axi_arid[3:0]`、`s_axi_araddr[31:0]`、`s_axi_arlen[7:0]`、`s_axi_arsize[2:0]`、`s_axi_arburst[1:0]`、`s_axi_arlock[0:0]`、`s_axi_arcache[3:0]`、`s_axi_arprot[2:0]`、`s_axi_arqos[3:0]`、`s_axi_arvalid/arready` | 同左 | 读地址 |
| R | `s_axi_rid[3:0]`、`s_axi_rdata[127:0]`、`s_axi_rresp[1:0]`、`s_axi_rlast`、`s_axi_rvalid/rready` | 同左 | 读数据 |
| 物理侧 | `ddr3_dq[15:0]`、`ddr3_dqs_*[1:0]`、`ddr3_addr[13:0]`、`ddr3_ba[2:0]` 等 | 同 Native | 连接 DDR3L 颗粒 |

原来的 `app_addr`、`app_cmd`、`app_en`、`app_rdy`、`app_wdf_*`、`app_rd_data*` **全部消失**，用户代码里若还写着 `.app_cmd(...)` 之类的端口会直接编译报错。

## 4.4 AXI 数据位宽能不能改？为什么本工程取 128

MIG 例程的参数注释给出了 AXI4 数据宽度的可选值（32/64/128/256，且必须不超过用户侧的 `APP_DATA_WIDTH`）。本工程 PHY Ratio = 4:1、用户侧 128 bit，因此至多取 128 bit。

本工程取 **128 bit** 的原因：

1. **与用户侧等宽**：一拍 16 B 直接对应 MIG 内部一次 128 bit 数据搬运，不需要窄转宽/宽转窄的打包拆包逻辑；
2. **带宽利用率最高**：每拍满载 16 字节，突发长度与地址步进关系最简单（+16 B）；
3. **例程默认匹配**：`example_top.v` 中 `C_S_AXI_DATA_WIDTH=128`、`prbs_addr & 0xFFFF_FFF0`、`C_AXI_NBURST_TEST=0` 全部按 128 bit 配置，无需改动。

如果改为 32/64 bit：MIG 内部要做位宽转换（upsizer），数据通道和地址对齐规则都会变化，例程的 `C_S_AXI_DATA_WIDTH`、地址掩码、突发拍摄数也要同步修改，调试复杂度明显上升。教学结论：**“AXI 侧参数要与用户侧参数配套，改一个就要整链联动”**；这与“参数由 DDR 侧推导而来”是同一个道理。

## 4.5 常见配置错误

| 错误 | 后果 | 正确做法 |
|---|---|---|
| `<PortInterface>` 写成 `AXI4` / `AXI4_SLAVE` | 解析不到合法枚举，生成失败或回退 | 必须是 `AXI` |
| 只改端口名不改 PORT 配置 | 生成出的 MIG 没有 `s_axi_*` | 改 `.prj` 或 GUI 勾选后重新 Generate |
| 用户代码继续写 `app_*` 端口 | 编译报“端口不存在” | AXI 版 MIG 只有 `s_axi_*` |
| AXI 地址按“字地址”理解 | 读写位置差 2 倍、地址错位 | AXI 是**字节地址**，每拍 16 B |
| 突发长度超过 4 KB | 违反协议，跨边界事务行为未定义 | 单次突发不跨 4 KB 边界，必要时拆分 |
| 把 `aresetn` 接成高有效 | 永远处于复位 | `aresetn` 低有效，来自 `~ui_clk_sync_rst` |
| 在用户 XDC 里再约束 DDR 管脚 | `IOSTDTYPE-1`/`BIVC-1` DRC | DDR 管脚只由 MIG 自动 XDC 约束 |
| `InputClkFreq` 与实际不符 | MIG 内部时钟方案错 | 200 MHz 与 `clk_wiz_0` 一致 |
| 在 `.prj` 和 XCI 里手工乱改 CONFIG | IP 损坏、生成不可复现 | 只改 `.prj`，由脚本 `CONFIG.XML_INPUT_FILE` 统一生成 |

> 脚本小坑：`create_ip` 返回的是新建的文件对象，不能拿来设置 IP 的 `CONFIG.*`；必须先 `get_ips mig_7series_0` 取 IP 对象，再 `set_property CONFIG.XML_INPUT_FILE ...`。项目脚本已经按正确写法封装。

---

# 第 5 章 AXI4 主设备：例程流量发生器剖析

## 5.1 为什么主设备直接用官方例程

AXI4 写一个合规的主设备，需要同时处理五通道握手、突发计数、`wlast/rlast`、ID、`bready/rready`、4 KB 边界等，代码量大且容易踩协议坑。MIG 生成的 example design 里已经包含一个经过验证的 **AXI4 流量发生器（traffic generator, TG）**，它会：

- 自动生成随机地址、随机突发长度、PRBS 写数据；
- 自动发起写事务、读事务；
- 自动比对读回数据并汇总错误标志；
- 连续循环测试，并在整段地址测完后给出 `test_cmptd` 脉冲。

用它作为主设备，可以先把“MIG 的 AXI4 接口本身是否能用”验证清楚，再考虑替换成自己的主设备。

## 5.2 example_top 结构

`rtl/example_design/example_top.v` 是 MIG 自动生成的例程顶层，本分支只对它增加了两个调试输出端口（`dbg_clk`、`dbg_bus`），激励与校验参数均未修改。

```mermaid
flowchart TB
    TOP["example_top"]
    MIG["mig_7series_0<br/>AXI4 Slave"]
    TG["mig_7series_v4_2_axi4_tg<br/>AXI4 主设备（流量发生器）"]
    RST["aresetn 生成<br/>always @(posedge clk) aresetn <= ~rst"]
    DBG["dbg_clk / dbg_bus[95:0]<br/>送给板级顶层的 ILA"]

    TOP --> MIG
    TOP --> TG
    TOP --> RST
    TOP --> DBG
    TG <-->|"AW / W / B / AR / R"| MIG
    RST -->|"aresetn 低有效"| TG
    MIG -->|"ui_clk (clk) / ui_clk_sync_rst (rst)"| TOP
    MIG -->|"init_calib_complete"| TG
```

例程顶层关键参数（`example_top.v` 声明）：

| 参数 | 取值 | 含义 |
|---|---|---|
| `BEGIN_ADDRESS` | `32'h00000000` | 测试地址范围起点 |
| `END_ADDRESS` | `32'h00FFFFFF` | 测试地址范围终点（16 MB） |
| `C_EN_WRAP_TRANS` | 0 | 关闭 WRAP 突发 |
| `C_AXI_NBURST_TEST` | 0 | 关闭窄突发 |
| `C_S_AXI_ID_WIDTH` | 4 | ID 宽 4 bit |
| `C_S_AXI_ADDR_WIDTH` | 32 | 地址宽 32 bit |
| `C_S_AXI_DATA_WIDTH` | 128 | 数据宽 128 bit |
| `RST_ACT_LOW` | 1 | 复位低有效 |
| `PRBS_EADDR_MASK_POS` | `32'hff000000` | 地址上限掩码（把随机地址限制在 16 MB 内） |

> 注：TG 模块自身还有 `PRBS_SADDR_MASK_POS` 默认 `32'h00002000`（地址下限掩码），例程顶层没有覆写它，使用模块默认值。

内部连接要点：

```verilog
// 例程用 ui_clk_sync_rst 取反得到 AXI 复位
always @(posedge clk) begin
    aresetn <= ~rst;                    // rst = ui_clk_sync_rst，高有效
end

mig_7series_v4_2_axi4_tg #(
    .C_S_AXI_DATA_WIDTH (C_S_AXI_DATA_WIDTH),   // 128
    .C_S_AXI_ADDR_WIDTH (C_S_AXI_ADDR_WIDTH),   // 32
    .C_S_AXI_ID_WIDTH   (C_S_AXI_ID_WIDTH),     // 4
    .C_BEGIN_ADDRESS    (BEGIN_ADDRESS),
    .C_END_ADDRESS      (END_ADDRESS)
) u_axi4_tg_inst (
    .aclk            (clk),           // = ui_clk, 100 MHz
    .aresetn         (aresetn),
    .init_cmptd      (init_calib_complete),
    .wdog_mask       (~init_calib_complete), // 校准前屏蔽看门狗
    // AW/W/B/AR/R 五通道直接与 MIG 的 s_axi_* 对接
    ...
);
```

## 5.3 流量发生器的内部模块分工

`mig_7series_v4_2_axi4_tg.v` 自身主要是“外壳 + 连线”，核心功能分布在四个子模块：

| 文件 / 模块 | 职责 | 教学关注点 |
|---|---|---|
| `mig_7series_v4_2_axi4_tg.v` | 顶层封装，把命令、数据、比对和 AXI 五通道串起来 | 端口如何与 `example_top` 对应 |
| `mig_7series_v4_2_axi4_wrapper.v` | AXI4 主设备协议引擎：拆成写状态机与读状态机，负责 AW/W/B 与 AR/R 时序 | `axi_wlen = blen_w`、`axi_wd_last`、`axi_wready/axi_wd_wready` 的用法 |
| `mig_7series_v4_2_tg.v` | 测试流程编排：决定什么时候发写/读命令、每轮更新种子、统计错误与完成 | `tg_compare_error`、错误标志锁存、`test_cmptd` |
| `mig_7series_v4_2_cmd_prbs_gen_axi.v` | 用 LFSR 生成 PRBS 的指令、突发长度、地址 | “为什么每个突发长度不一样、地址乱跳” |
| `mig_7series_v4_2_data_gen_chk.v` | 生成 PRBS 写数据并作为读回数据的期望值进行比对 | 数据一致性如何自检 |

## 5.4 一次写事务的完整路径

1. **命令阶段**：`mig_7series_v4_2_tg` 在 `TG_GEN_PRBS` 状态计算本笔事务的 `blen`（突发拍数）与 `addr`（字节地址），并发出 `cmd`。
2. **AW 阶段**：`axi4_wrapper` 进入 `AXI_WRCTL`，把 `addr`、`blen_w`、`size`、`burst` 放到 `s_axi_aw*`，等 `awvalid & awready` 握手。
3. **W 阶段**：`axi4_wrapper` 逐拍输出 `wdata`，并按 `wr_len_cntr` 计数；最后一拍置 `wlast`。中间若 `wready=0`，状态机进入 `AXI_WRDAT_WT` 等待，数据保持稳定。
4. **B 阶段**：`axi4_wrapper` 进入 `AXI_WRRESP_WT`，等 `bvalid` 并给出 `bready`；握手后写事务完成，写 ID 计数器 `wr_cntr` 加 1。
5. **下一笔**：TG 回到 `GEN_PRBS` 生成下一个随机命令。

关键源码（`mig_7series_v4_2_axi4_wrapper.v`）：

```verilog
assign axi_waddr = addr_w;
assign axi_wlen  = blen_w;               // AXI 突发长度字段
assign axi_wsize = ctl_w[2:0];           // 128bit 时为 3'b100
assign axi_wburst = {1'b0, wrap_w} + 2'b01; // wrap_w=0 → 2'b01 INCR
// 最后一拍：写状态机进入 AXI_WRDAT_LST 时置起 axi_wd_last
//（端口在 example_top 中接 s_axi_wlast），判断依据是 wr_len_cntr 与 blen_w

// 写响应：必须看到 bvalid 才离开 AXI_WRRESP_WT
wstate[AXI_WRRESP_WT]: begin
    if (wr_cmd_timeout)
        next_wstate[AXI_WRTO] = 1'b1;
    else if (axi_wd_bvalid & (EN_UPSIZER == 1 || (EN_UPSIZER == 0 & axi_wready_l)))
        next_wstate[AXI_WRIDLE] = 1'b1;
    else
        next_wstate[AXI_WRRESP_WT] = 1'b1;
end
```

这也解释了 ILA 中看到的 **AW=8、W=1513、B=9** 的时序关系：本设计的 TG 写路径是**非流水**的——每笔突发要等到 B 响应后才发下一笔 AW；窗口起点前已经有一笔 AW 在途，因此窗口里出现 9 个 B 与 9 个 WLAST，但只采到 8 个 AW。

## 5.5 一次读事务与数据比对

1. TG 发读命令，`axi4_wrapper` 在 AR 通道给出 `araddr/arlen/arsize/arburst`，握手后等待 R 数据。
2. 从设备逐拍返回 `rdata`，末拍 `rlast=1`；主设备在 `rready=1` 时接收（本例程 R 通道通常保持 ready）。
3. `data_gen_chk` 根据同一套 PRBS 种子计算出“这一拍应该读到什么”，逐拍与 `rdata` 比对；不一致置起 `msmatch_err`。
4. 错误汇总（`mig_7series_v4_2_tg.v`）：

```verilog
assign tg_compare_error = cmd_err | data_msmatch_err | write_err | read_err;
```

四个子错误的含义：

| 信号 | 触发原因 |
|---|---|
| `cmd_err` | 命令超时 / 命令未被接受（看门狗） |
| `data_msmatch_err` | 读回数据与 PRBS 期望值不一致 |
| `write_err` | 写事务未按时完成（写状态机超时/异常） |
| `read_err` | 读响应错误或读事务异常 |

错误标志在 `TG_IDLE` 或复位时清零，其余时间**锁存**：一旦出错，`tg_compare_error=1` 会一直保持到复位，`led_fail` 点亮。这是好事——错误不会一闪而过被漏掉。

## 5.6 PRBS：为什么突发长度和地址都在乱跳

PRBS（Pseudo-Random Binary Sequence，伪随机二进制序列）用线性反馈移位寄存器（LFSR）产生，规律确定但统计上像随机数。例程用它生成三类激励：

| 激励 | 生成模块 | 生成规则 | 现象 |
|---|---|---|---|
| 突发长度 `blen` | `cmd_prbs_gen_axi`，`PRBS_CMD="BLEN"` | 8 位随机数，0～255，对应 1～256 拍 | 每个 AW 后面的 W 拍数不等（实测 39～253 拍） |
| 地址 `addr` | `cmd_prbs_gen_axi`，`PRBS_CMD="ADDRESS"` | 32 位随机地址，限制在 16 MB 内，且 `& 0xFFFF_FFF0` 强制 16 B 对齐 | AW/AR 地址看起来乱跳，但都满足 16 B 对齐 |
| 写数据 `wdata` | `data_gen_chk` | PRBS 数据扩展到 128 bit | 读回值应与写数据一致 |

**教学要点**：

- 例程地址不是顺序递增，不能用“地址应逐笔 +16”来判断是否出错；
- 例程突发长度是随机值，不能用“每笔都该 8 拍”来判断是否正常；
- 真正可靠的判据是：**每笔 AW 后有相应数量的 W 拍并以 WLAST 结束、收到 B 响应、读回数据比对无错**。

## 5.7 复位、看门狗与启动条件

- **AXI 复位**：例程用 `aresetn <= ~rst` 从 MIG 的 `ui_clk_sync_rst` 取反得到，低有效。
- **校准前不发业务**：`init_cmptd` 接 `init_calib_complete`；TG 必须等校准完成后才开始发包。
- **看门狗屏蔽**：`.wdog_mask(~init_calib_complete)`，校准阶段看门狗超时被屏蔽，避免误报 `cmd_err/write_err`。
- **完成脉冲**：整段地址（0～16 MB）测试完成后，TG 在 `TG_UPDT_CNTR -> TG_IDLE` 产生 `test_cmptd` 脉冲。

## 5.8 如果自己写一个最小 AXI4 主设备

本分支为了先验证 MIG 的 AXI4 接口，直接用了官方 TG。后续课程可以让学生自己写。最小可用的写主设备状态机如下（**教学示意，非本工程源码**）：

```verilog
// 教学示意：固定长度写突发，AW -> W 多拍 -> 等 B
localparam LEN = 8'd15;          // 16 拍突发 = 256 字节
reg [1:0] st;
reg [8:0] beat;
always @(posedge clk or negedge aresetn) begin
    if (!aresetn) begin
        st <= S_IDLE; beat <= 0;
    end else case (st)
    S_IDLE: if (start) begin
        // AW 通道：地址 16B 对齐，LEN 为拍数-1
        awaddr_q <= addr; awlen_q <= LEN; awsize_q <= 3'b100;
        awburst_q <= 2'b01; awid_q <= 4'h0; awvalid_q <= 1'b1;
        st <= S_AW;
    end
    S_AW: if (awvalid_q && s_axi_awready) begin
        awvalid_q <= 1'b0; st <= S_W; beat <= 0;
    end
    S_W: begin
        wvalid_q <= 1'b1; wdata_q <= data[beat]; wstrb_q <= 16'hFFFF;
        wlast_q <= (beat == LEN);
        if (wvalid_q && s_axi_wready)
            if (beat == LEN) begin
                wvalid_q <= 1'b0; wlast_q <= 1'b0; st <= S_B;
            end else beat <= beat + 1;
    end
    S_B: begin
        bready_q <= 1'b1;
        if (s_axi_bvalid && bready_q) begin
            bready_q <= 1'b0; st <= S_IDLE; done <= 1'b1;
        end
    end
    endcase
end
```

写主设备要特别注意：

1. `awvalid`、`wvalid`、`wlast` 都要保持到对应 `ready` 握手完成；
2. 突发拍数严格等于 `awlen + 1`，最后一拍 `wlast=1`；
3. 必须等 B 握手才算写完成；
4. 若 `awlen` 较长，注意 4 KB 边界，必要时拆成多笔；
5. `wstrb` 全 1 表示整拍有效；只写部分字节时才需要按字节关闭。

---

# 第 6 章 板级顶层、时钟复位与 ILA

## 6.1 顶层结构

板级顶层 `rtl/axi_top.v` 只做四件事：时钟、复位、LED、ILA；所有 AXI 事务都在 `example_top` 里完成。

```mermaid
flowchart LR
    OSC["50 MHz 晶振 H4"] --> CW["clk_wiz_0<br/>MMCM → 200 MHz"]
    CW -->|"clk_200m"| EX["example_top"]
    EX -->|"ui_clk = 100 MHz"| MIG["mig_7series_0"]
    MIG -->|"DDR3L 物理接口"| DDR[("GDP1BFLM<br/>DDR3L")]
    EX -->|"tg_compare_error / init_calib_complete"| LED["LED 指示"]
    EX -->|"dbg_clk / dbg_bus[95:0]"| ILA["ila_0<br/>深度 2048"]
    CW -->|"mmcm_locked"| SYNC["4 拍同步释放"]
    SYNC -->|"sys_rst_n_sync → sys_rst"| EX
```

## 6.2 时钟链

```
50 MHz 晶振（H4）
  └─ clk_wiz_0（MMCM：×16 / ÷4）→ 200 MHz（clk_200m）
       └─ example_top.sys_clk_i → mig_7series_0
            ├─ 内部 DDR CK = 400 MHz（给 DDR3L 颗粒）
            └─ ui_clk = 100 MHz（给 TG、AXI 通道、ILA 采样）
```

- `InputClkFreq=200` 必须与 `clk_wiz_0` 的 200 MHz 一致。
- `ui_clk` 不是 MIG 外部再分频得到的，而是 MIG 内部 MMCM 按 4:1 PHY Ratio 产生；ILA 采样时钟 `dbg_clk` 直接取 `ui_clk`。
- `clk_200m` 同时给 MIG 的 `sys_clk` 与 IDELAYCTRL 参考时钟，因此 MIG 配置里参考时钟选 `Use System Clock`。

## 6.3 复位链

```mermaid
flowchart LR
    LOCK["mmcm_locked"] --> RST4["rst_sync[3:0]<br/>4 拍移位寄存器"]
    RST4 -->|"rst_sync[3] & mmcm_locked"| SYS["sys_rst_n_sync<br/>= 1 释放"]
    SYS -->|"接 example_top.sys_rst"| MIG["MIG<br/>SysResetPolarity = ACTIVE LOW"]
    MIG -->|"ui_clk_sync_rst（高有效）"| EX["example_top 内取反<br/>aresetn <= ~rst"]
    EX -->|"aresetn（低有效）"| TG["AXI4 主设备 / 逻辑"]
```

要点：

1. `clk_wiz_0` 的 `resetn` 在诊断版固定接 1，MMCM 锁定后 `rst_sync` 逐拍移入 1，4 拍后释放 `sys_rst`。
2. MIG 配置 `SysResetPolarity = ACTIVE LOW`，因此**释放复位时 `sys_rst` 必须是 1**。极性搞反（例如把低有效按键直接接进去）会让 MIG 永久处于复位，`ui_clk` 停摆，ILA 也就抓不到任何东西。
3. MIG 输出的 `ui_clk_sync_rst` 是高有效；例程在 `ui_clk` 下取反得到低有效 `aresetn` 给 AXI 逻辑。
4. 说明：当前 `axi_top.v` 的复位链只依赖 MMCM 锁定，外部按键 `sys_rst_n` 已约束但未参与逻辑（与 Native 调试版相同）。若需要按键复位，把 `sys_rst_n` 加入 `rst_sync` 的异步复位条件即可。

## 6.4 LED 指示

| LED | 管脚 | 逻辑 | 含义 |
|---|---|---|---|
| `led_busy` | E22 | `~init_calib_complete` | 亮 = MIG 还在初始化/校准 |
| `led_pass` | E21 | `init_calib_complete & ~tg_compare_error` | 亮 = 校准完成且到目前为止无自检错误 |
| `led_fail` | D21 | `tg_compare_error` | 亮 = 例程自检出错（错误锁存到复位） |

`led_pass` 亮只代表到目前为止没有报错，例程是连续运行的；真正要确认“整段测试完整跑完”需要看 `test_cmptd` 或更长时间窗口。

## 6.5 约束文件

`xdc/axi_top.xdc` 只约束非 DDR 信号：

| 信号 | 管脚 | 电平标准 | 说明 |
|---|---|---|---|
| `sys_clk` | H4 | SSTL135 | 50 MHz，周期 20 ns |
| `sys_rst_n` | R14 | LVCMOS33 | 按键输入（当前未接入复位链） |
| `led_pass` | E21 | LVCMOS33 | LED1 |
| `led_fail` | D21 | LVCMOS33 | LED2 |
| `led_busy` | E22 | LVCMOS33 | LED3 |

两条经验约束：

```tcl
# H4 位于 Bank 35 的 MRCC，经 backbone 路由到 MMCM
set_property CLOCK_DEDICATED_ROUTE BACKBONE \
    [get_nets -hierarchical -filter {NAME =~ "*clk_in1*clk_wiz*"}]
```

DDR3L 的全部管脚、DQS、DM、ODT、SSTL135 电平约束由 MIG 生成的 XDC 自动管理，用户约束里不能再重复写。

## 6.6 ILA 探针设计

ILA 采样 `dbg_clk`（= `ui_clk`，100 MHz），深度 2048，单个 96 bit 探针 `probe0[95:0]`。为了在 96 位内既看到五通道握手，又看到地址/数据低 16 位，打包顺序如下（`example_top.v` 末尾）：

```verilog
assign dbg_clk = clk;
assign dbg_bus = {
    s_axi_araddr[15:0],   // [95:80] 读地址低16位（字节地址）
    s_axi_rdata[15:0],    // [79:64] 读数据低16位
    s_axi_wdata[15:0],    // [63:48] 写数据低16位
    s_axi_awaddr[15:0],   // [47:32] 写地址低16位
    5'b0,                 // [31:27] 保留
    aresetn,              // [26]
    rst,                  // [25] ui_clk_sync_rst（高有效）
    mmcm_locked,          // [24]
    read_err,             // [23]
    write_err,            // [22]
    data_msmatch_err,     // [21]
    cmd_err,              // [20]
    s_axi_rlast,          // [19]
    s_axi_wlast,          // [18]
    r_hs,                 // [17] rvalid & rready
    s_axi_rready,         // [16]
    s_axi_rvalid,         // [15]
    ar_hs,                // [14] arvalid & arready
    s_axi_arready,        // [13]
    s_axi_arvalid,        // [12]
    b_hs,                 // [11] bvalid & bready
    s_axi_bready,         // [10]
    s_axi_bvalid,         // [9]
    w_hs,                 // [8] wvalid & wready
    s_axi_wready,         // [7]
    s_axi_wvalid,         // [6]
    aw_hs,                // [5] awvalid & awready
    s_axi_awready,        // [4]
    s_axi_awvalid,        // [3]
    test_cmptd,           // [2]
    tg_compare_error,     // [1]
    init_calib_complete   // [0]
};
```

位定义完整表见 README.md 第 4 节，分析脚本 `analyze_ila_axi.py` 使用的是同一套位映射。

> 只引低 16 位地址/数据是为了把 4 条通道的握手和错误标志塞进 96 位探针；完整 128 bit 数据比对由例程内部的 `data_gen_chk` 完成，ILA 只用于人工目视检查和握手计数。

## 6.7 对例程代码的唯一改动

所有 `rtl/example_design/*` 文件都是从 MIG 生成的 `example_design` 目录原样复制，只有 `example_top.v` 增加了：

- 两个输出端口 `dbg_clk`、`dbg_bus[95:0]`；
- 文件末尾的一组 `assign`（上面的打包逻辑）。

`mig_7series_v4_2_axi4_tg.v` 等 5 个流量发生器文件**一字未改**，以保证激励、PRBS 种子、比对逻辑与官方一致，验证结果可复现。

---

# 第 7 章 上板验证与性能分析

## 7.1 验证流程与命令

```bash
# 1. 重建工程与 IP（若已有工程且未改 IP 可跳过）
vivado -mode batch -source scripts/build_project.tcl

# 2. 综合、实现、生成 bit/ltx
vivado -mode batch -source scripts/run_impl.tcl

# 3. 开发板上电、连接 JTAG，下载并抓 ILA，导出 sim/ila_capture.csv
vivado -mode batch -source scripts/hw_capture_axi.tcl

# 4. 解析 CSV
python scripts/analyze_ila_axi.py
```

抓取脚本的导出链固定为四步，缺一不可：

```tcl
run_hw_ila $ila
wait_on_hw_ila $ila
upload_hw_ila_data $ila
write_hw_ila_data -csv_file -force $csv $d
```

ILA 配置为 `CONTROL.CAPTURE_MODE ALWAYS`、`TRIGGER_MODE BASIC_ONLY`、深度 2048、触发位置 0；没有设置额外触发条件，所以采样窗口的第一点即触发点（CSV 第一行 `TRIGGER=1`），得到的是上电运行中任意 20.48 µs 的窗口。

## 7.2 编译与上板实测结果

| 检查项 | 结果 |
|---|---|
| 综合 / 实现 / 生成 bitstream | 0 Error、0 Critical Warning，成功 |
| 时序（routed） | WNS = **+0.960 ns**，WHS = **+0.053 ns**，WPWS = 0.000 ns |
| bit / ltx | `xpr/ddr_axi.runs/impl_1/axi_top.bit`、`axi_top.ltx` |
| 下载与 ILA | 成功，ILA `FULL`，2048 点，CSV 2051 行 |
| `init_calib_complete` | **1** |
| `mmcm_locked` | **1** |
| `ui_clk_sync_rst` / `aresetn` | 0 / 1（复位已释放） |
| `cmd_err / write_err / read_err / data_msmatch_err` | **全为 0** |
| `tg_compare_error` | **0** |
| AXI 握手计数（窗口内） | **AW=8、W=1513、B=9、AR=2、R=55** |
| `test_cmptd` | 窗口内未出现（原因见 7.4） |

分析脚本结论：

```
>>> 上板 AXI4 读写通路通过：校准完成、五通道有握手、例程未报错
```

## 7.3 写突发逐笔核对

窗口内共有 9 笔写突发（第 1 笔的 AW 在采样窗口开始前发出，所以窗口内只看到 8 个 AW）：

| 突发 | 窗口内 W 拍数 | WLAST 样本 | B 响应样本 | B 相对 WLAST 延迟 |
|---|---|---|---|---|
| 1 | 106（跨窗口起点，长度不完整） | 146 | 148 | 2 拍 |
| 2 | 253 | 450 | 452 | 2 拍 |
| 3 | 249 | 750 | 752 | 2 拍 |
| 4 | 241 | 1063 | 1065 | 2 拍 |
| 5 | 225 | 1336 | 1338 | 2 拍 |
| 6 | 193 | 1604 | 1606 | 2 拍 |
| 7 | 130 | 1770 | 1772 | 2 拍 |
| 8 | 39 | 1824 | 1826 | 2 拍 |
| 9 | 77 | 1922 | 1924 | 2 拍 |

合计 1513 拍 W、9 个 WLAST、9 个 B，每个 B 都在 WLAST 后 2 拍握手。

读图要点：

1. **AW=8 与 B=9**：窗口起点前已经有一笔 AW 在途，因此 B 比窗口内 AW 多一个；最后一个窗口内 AW（1834）在 1924 等到 B，没有悬挂事务。
2. **W 的拍数参差**：这是 5.6 节 PRBS 随机长度造成的，不是数据错位。判断依据是每笔都有 WLAST，并且都收到 B。
3. **W 通道反压**：各突发内存在若干拍 `wready=0`（`wvalid=1` 保持等待），这是 MIG 内部写 FIFO/刷新/命令调度的正常反压；最长握手间隔约 30 拍，随后均恢复。
4. **窗口末尾读到一半**：1924 之后出现 AR（1932、2007）并开始返回 R（55 拍），窗口结束时读事务尚未结束，属采样窗口截断，不是读通道卡住。
5. **窗口末尾状态**：`wvalid=0、bvalid=0、awvalid=0`，AXI 处于空闲态。

## 7.4 数据一致性与 `test_cmptd` 说明

- **写数据**：`wdata[15:0]` 中既出现初始值 `0xa5a5`，也出现 PRBS 序列（`0x9e7b、0x3cf6、0x7929、0xf297、0xe5eb、0xcb13、0x9626、0x2c4c…`）。
- **读数据**：`rdata[15:0]` 前 16 个与写数据中出现过的 PRBS 值一致（`0x9e7b、0x3cf6、0x7929…`），说明数据确实经 DDR3L 写进去又读回来了。
- **全宽度比对**：ILA 只看低 16 位，真正的一致性结论来自例程 `data_gen_chk` 对 128 bit 逐拍比对，其错误位 `data_msmatch_err = 0` 且 `tg_compare_error = 0`。
- **`test_cmptd` 未出现**：一轮测试要遍历 0～16 MB（约 105 万拍 × 16 B），按 100 MHz 估算单是数据传输就约 10.5 ms，再考虑停顿约 14 ms 量级，远大于 20.48 µs 的采样窗口；窗口内抓不到完成脉冲完全正常。它只是“整段完成”脉冲，不是通过判定条件。

## 7.5 性能分析

### 7.5.1 理论峰值

| 口径 | 计算 | 数值 |
|---|---|---|
| DDR 物理峰值 | 400 MHz × 2（双沿）× 16 bit | 12.8 Gb/s = **1.6 GB/s** |
| 用户接口峰值 | 100 MHz × 128 bit | 12.8 Gb/s = **1.6 GB/s** |
| 单拍数据量 | 128 bit / 8 | 16 B |
| 最大突发数据量 | 256 拍 × 16 B | 4096 B |

物理侧与用户侧峰值相等，说明 4:1 PHY Ratio 的位宽/时钟换算没有带宽损失。

### 7.5.2 本窗口实测

| 指标 | 计算 | 结果 |
|---|---|---|
| W 通道占空比 | 1513 / 2048 | 73.9% |
| 窗口内写数据量 | 1513 拍 × 16 B | 24,208 B |
| 窗口时长 | 2048 / 100 MHz | 20.48 µs |
| 窗口写方向带宽 | 24,208 B ÷ 20.48 µs | **≈ 1.18 GB/s** |
| 若算上同时返回的读数据 | (24,208+880) B ÷ 20.48 µs | ≈ 1.23 GB/s |
| 相对峰值 | 1.18 ÷ 1.6 | ≈ 73.9% |

这个 ≈1.18 GB/s 是“20.48 µs 随机窗口内写方向的有效带宽”，包含：
- 突发之间的 B 响应等待与下一笔 AW 的间隔（B 响应 2 拍 + AW 到 W 的 turnaround）；
- MIG 写 FIFO 反压（`wready=0`）；
- PRBS 随机地址带来的 Bank 冲突、行未命中（row miss）与刷新开销。

它不是完整测试的平均吞吐（还要取决于读段与写段的占比），但可以说明两点：
- 128 bit × 100 MHz 的端口在长突发下确实能把写通道推到 GB/s 量级；
- 相比 Native 的每轮 16 笔短事务（双向约 592 MB/s，含 20 拍空转和读等待），AXI4 的**变长突发**大幅摊薄了地址/响应开销，但随机地址仍会吃掉一部分带宽。

### 7.5.3 与 Native 工程如何公平比较

| 项目 | Native 主工程 | AXI4 分支 |
|---|---|---|
| 事务长度 | 固定 8 拍 | PRBS 1～256 拍 |
| 地址模式 | 顺序递增，低偏移 | PRBS 随机、16 B 对齐 |
| 测法 | 每轮 16 写 + 16 读，含 20 拍 gap | 连续随机读写，整段 16 MB 循环 |
| 观测口径 | 整轮周期数求双向平均（≈592 MB/s，约峰值 18.5%） | 20.48 µs 窗口写方向瞬时（≈1.18 GB/s，约峰值 73.9%） |

两者口径不同，不能直接说“AXI 比 Native 快 2 倍”。要比较协议效率，需构造相同事务长度、相同地址模式（顺序 vs 随机）、相同读写比例的测试；这也是留给学生的实验设计题。

---

# 第 8 章 调试注意事项

## 8.1 排查顺序

```mermaid
flowchart TB
    A["1. 硬件与 JTAG<br/>get_hw_targets 非空、下载成功"] --> B["2. 时钟<br/>mmcm_locked=1、ui_clk 心跳/ILA 有采样"]
    B --> C["3. 复位<br/>ui_clk_sync_rst=0、aresetn=1"]
    C --> D["4. 校准<br/>init_calib_complete=1"]
    D --> E["5. AXI 握手<br/>AW/W/B/AR/R 均有握手"]
    E --> F["6. 突发完整性<br/>WLAST/RLAST、B 数匹配 AW"]
    F --> G["7. 错误标志<br/>四个 err 全 0、tg_compare_error=0"]
    G --> H["8. 数据与性能<br/>比对一致、估算带宽"]
```

先用 ILA 确认“活着”（时钟、复位、校准），再确认“通”（五通道握手），最后才看“对”（错误标志与比对结果）。顺序颠倒会把时钟问题误判成数据问题。

## 8.2 现象—原因—手段速查

| 现象 | 最可能原因 | 排查手段 |
|---|---|---|
| `get_hw_targets` 为空、Vivado 提示 No matching targets | 开发板未上电 / JTAG 线没插 / 驱动未装 | 查系统 USB 设备；上电后重连 `localhost:3121` |
| ILA 列表为空、ILA 抓不到数据 | `ui_clk` 停摆（复位极性/时钟未锁定） | 查 `mmcm_locked`、`rst`、`aresetn`；核对 `sys_rst` 极性 |
| `init_calib_complete` 一直为 0 | 复位未释放、时钟频率与 `InputClkFreq` 不一致、DDR 引脚/电平错 | 按 6.3 节核对复位链；确认 `clk_wiz_0` 输出 200 MHz；检查 MIG XDC |
| `awvalid` 有、`awready` 无 | 从设备未就绪/校准未完成 | 先查 `init_calib_complete`；再查 AW 通道 |
| AW 很多、W 很少 | W 通道没发数据，或 W 卡在 `wready` | 查 `wvalid/wready`、`wlast`；确认 `awlen` 与数据源长度一致 |
| **AW 少、W 很多** | **正常 AXI4 突发（1 AW 对应 awlen+1 拍 W）** | 统计 WLAST 数是否等于突发数，B 是否每笔都有 |
| 有 WLAST 但无 B / B 少于 AW | 写未完成：WLAST 拍数不对、bready 未给、写超时 | 查 `bvalid/bready`、`wlast` 与 AW 的配对；看 `write_err` |
| B 比 AW 多一个 | 窗口跨事务，起点前有在途 AW | 看窗口前是否有 AW；以“末尾无悬挂”为准 |
| AR 有、R 无；R 不出现 RLAST | `rready` 未给、读响应异常、读数据被截断 | 查 R 通道 `rvalid/rready/rlast`；窗口太短也会截断 |
| `tg_compare_error=1` | 四个子错误之一：命令超时/写超时/读错/数据不符 | 分别看 `cmd_err/write_err/read_err/data_msmatch_err` |
| `data_msmatch_err=1` | 读回值与 PRBS 期望不符、地址/长度/复位中途改变 | 查地址对齐、awlen 与 wlast、复位、DDR 引脚 |
| `test_cmptd` 没抓到 | 采样窗口（20.48 µs）远短于整段 16 MB 测试 | 不是失败判据；看 `tg_compare_error=0` 与握手即可 |
| 地址看起来乱跳 | PRBS 随机地址，属正常激励 | 检查地址低 4 位为 0（16 B 对齐）即可 |
| 地址错位/数据写到别处 | 把 AXI 地址当成字地址、未按 16 B 对齐 | AXI 是字节地址；`addr[3:0]` 必须为 0 |
| 自己主设备仿真报 4 KB 越界 | 突发跨 4 KB 边界 | 在发包前按当前地址截断 `awlen`，到边界后另起一笔 |
| 用户 XDC 报 `IOSTDTYPE-1` / `BIVC-1` | 与 MIG 自动 XDC 重复约束 DDR 引脚 | 删除用户 XDC 中的 DDR 约束 |
| 实现报 `Place 30-575` | MRCC 到 MMCM 时钟路由限制 | 加 `CLOCK_DEDICATED_ROUTE BACKBONE` |
| 抓取 CSV 只有表头 | 导出链缺步骤 | 必须四步：run → wait → upload → write_hw_ila_data |
| 时序 WNS 为负 | 逻辑级数/时钟约束问题 | 看 timing report；本工程 WNS=+0.960 ns 满足 |

## 8.3 讲课时必须纠正的五个误解

1. **“AW 没有每拍都来，是卡住了”**：一个 AW 对应一整笔突发，W 通道可以连续很多拍；用 WLAST 数量判断突发数，用 B 数量判断完成数。
2. **“W 拍数应该固定等于 AWLEN”**：协议定义的是 `awlen+1` 拍；例程的 `awlen` 由 PRBS 随机生成，所以每笔突发长度不同是正常的。
3. **“地址应该每笔 +16”**：例程地址由 PRBS 生成，只要 16 B 对齐、在地址范围内就合法；顺序地址测试应关闭 PRBS 或自己写主设备。
4. **“收到 WLAST 写就完成了”**：必须等 B 通道握手；B 之前数据可能还在 MIG 内部 FIFO 里，未真正写入 DDR。
5. **“AXI 地址就是 Native 的 app_addr”**：AXI 是字节地址，Native 是 16 bit 字地址，差 2 倍且步长不同（16 B vs 8 字）。

## 8.4 本分支真实踩过的坑

| 阶段 | 现象 | 根因 | 处理 |
|---|---|---|---|
| 建工程 | MIG 生成不接受 `PortInterface` 写法 | `.prj` 枚举必须是 `AXI`，不是 `AXI4` | 改为 `AXI` 后成功生成 `s_axi_*` 端口 |
| 配置脚本 | `create_ip` 后设置 CONFIG 不生效 | `create_ip` 返回文件对象，不是 IP 对象 | 用 `get_ips` 取 IP 对象再 `CONFIG.XML_INPUT_FILE` |
| 引脚约束 | DRC `IOSTDTYPE-1` / `PLACE 30-575` | 用户 XDC 与 MIG 重复约束 DDR 管脚；MRCC 路由限制 | 用户 XDC 删除 DDR 管脚；加 `CLOCK_DEDICATED_ROUTE BACKBONE` |
| 首次上板 | 找不到 JTAG 目标 | 当时下载器未连接/未供电 | 检查 USB 设备，重新连接后 `get_hw_targets` 正常 |
| 复位 | `ui_clk` 停摆、ILA 不可见 | `sys_rst` 极性理解反了（ACTIVE LOW 需释放为 1） | 改为同步释放后 `sys_rst=1`，`mmcm_locked=1`，`aresetn=1` |
| 抓取 | CSV 只有表头 | 缺 `wait_on_hw_ila` / `upload_hw_ila_data` | 按四步导出链补齐 |
| 读波形 | AW=8、W=1513，误以为写卡住 | 未理解 AXI4 突发（1 AW → 多拍 W）与 PRBS 长度 | 统计 WLAST 与 B 延迟（恒 2 拍），确认 9 笔突发全部完成 |

## 8.5 使用 ILA 抓取的实操细节

- 采样深度 2048 @ 100 MHz 只有 20.48 µs，适合看若干笔 AXI 事务的握手细节，不适合覆盖整段 16 MB 测试完成；要抓 `test_cmptd` 需大幅增加深度或加触发条件，但通常没必要。
- 若想稳定抓到某个事件（例如某次 WLAST），可把 `CONTROL.TRIGGER_MODE` 改为 `BASIC_ONLY` 并对探针位设置条件触发；本工程的默认抓取是“立即触发、自由运行”。
- CSV 中 `TRIGGER` 列第一行为 1 表示采样起点即触发点；不要误以为必须出现“触发时刻在窗口中间”。
- ILA 只能看到探针打包的低 16 位数据；完整数据正确性由例程内部自检给出，两者要结合使用。

## 8.6 什么时候该用 Native，什么时候该用 AXI

| 场景 | 推荐接口 | 理由 |
|---|---|---|
| 教学：从零理解 DDR 读写 | Native | 信号少、事务粒度固定、波形直观 |
| 接 MicroBlaze / DMA / AXI Interconnect | AXI4 | 标准协议，现成 IP 可直接对接 |
| 需要长突发、高吞吐、多 outstanding | AXI4 | 突发 1～256 拍，支持地址与数据流水 |
| 极简自定义数据通路、资源敏感 | Native | 无协议转换开销，逻辑最少 |
| 需要寄存器配置接口 | 都不直接支持 AXI4-Lite | 需在 AXI4 之上桥接，或用 AXI4-Lite-to-AXI4 转换 |

---

# 附录 A 课时安排建议（2 次 × 90 分钟）

| 次 | 内容 | 当堂产出 |
|---|---|---|
| 1 | 第 1～4 章：AXI4 五通道与握手、突发规则、AXI 侧参数、MIG 只改 `PortInterface=AXI` | 画出五通道图；写出 1.6 GB/s 的推导；填一张 AXI 端口参数表 |
| 2 | 第 5～8 章：例程流量发生器、PRBS、时钟复位链、ILA 实测、带宽与调试 | 从 CSV 数出 AW/W/B/WLAST；解释 AW=8 而 B=9；独立完成一次抓取与分析 |

# 附录 B 思考题

1. AXI4 的五通道分别是什么、方向如何？哪两个通道共同构成一笔写事务？→ AW + W；B 是写响应；AR + R 是读事务。
2. `awlen = 8'd15` 表示多少拍数据？在 128 bit 数据宽度下是多少字节？→ 16 拍；16×16 B = 256 B。
3. 为什么一个 AW 可以跟多达 256 拍 W，而不会被认为“多发数据”？→ AXI4 协议规定突发长度为 `awlen+1`，W 通道最后一拍由 `wlast` 标记。
4. 本工程 AXI 数据宽度为什么取 128 bit 而不是 32 bit？→ 与 MIG 用户侧 128 bit 等宽，一拍 16 B，无需窄转宽；改窄会引入转换并需同步改例程参数。
5. `app_addr` 和 `s_axi_awaddr` 的步长分别代表多少字节？→ Native 步长 8 字 ×2 B = 16 B；AXI 步长 16 B，直接是字节地址的 16 增量。
6. 为什么 256 拍 × 16 B = 4 KB 与 AXI 的 4 KB 边界规则有联系？→ 最长突发 256 拍恰好 4 KB，协议禁止跨 4 KB，因此起点必须 4 KB 对齐（或截短突发）。
7. 为什么 ILA 窗口里 AW=8、W=1513、B=9 仍然说明没有卡住？→ 1 个 AW 对应变长突发；每个 WLAST 后 2 拍收到 B；9 个 B 对应 9 个突发（含窗口前发出的 1 个 AW），最后一个 AW 也在窗口内等到 B。
8. 例程地址为什么是乱序的？这对性能有什么影响？→ PRBS 随机地址（16 B 对齐）；随机地址容易引起 DDR Bank 冲突和行未命中，降低有效带宽。
9. 三个真实错误：`cmd_err / data_msmatch_err / write_err` 分别可能由什么引起？→ 命令超时/未接受；读回数据与 PRBS 期望不符；写事务超时或未完成。
10. `test_cmptd` 在窗口内为 0 是否说明测试没通过？为什么？→ 不是；只是 20.48 µs 窗口远短于 16 MB 整轮测试，通过判据是校准完成 + 无错误标志 + 握手正常。

# 附录 C 命令速查

```bash
# 重建工程与 IP
vivado -mode batch -source scripts/build_project.tcl

# 综合 + 实现 + bitstream
vivado -mode batch -source scripts/run_impl.tcl

# 下载并抓 ILA（需开发板上电并连接 JTAG）
vivado -mode batch -source scripts/hw_capture_axi.tcl

# 解析 ILA CSV
python scripts/analyze_ila_axi.py
```

Vivado 硬件管理常用 Tcl：

```tcl
open_hw_manager
connect_hw_server -url localhost:3121
puts [get_hw_targets]
open_hw_target [lindex [get_hw_targets] 0]
set hwdev [lindex [get_hw_devices] 0]
set_property PROGRAM.FILE  <bit>
set_property PROBES.FILE   <ltx>
program_hw_devices $hwdev
```

# 附录 D 速查卡

**AXI4 五个通道（本工程信号名）**

| 通道 | 信号（前缀 `s_axi_`） | 拍数规则 |
|---|---|---|
| AW | `awid/awaddr/awlen/awsize/awburst/awvalid/awready` | 1 次地址 |
| W | `wdata/wstrb/wlast/wvalid/wready` | `awlen+1` 拍，末拍 `wlast` |
| B | `bid/bresp/bvalid/bready` | 每笔写 1 次响应 |
| AR | `arid/araddr/arlen/arsize/arburst/arvalid/arready` | 1 次地址 |
| R | `rid/rdata/rresp/rlast/rvalid/rready` | `arlen+1` 拍，末拍 `rlast` |

**MIG AXI 关键参数**

| 参数 | 值 |
|---|---|
| `PortInterface` | `AXI` |
| `C_S_AXI_DATA_WIDTH` | 128 |
| `C_S_AXI_ADDR_WIDTH` | 32 |
| `C_S_AXI_ID_WIDTH` | 4 |
| `awlen` 最大拍数 | 256 |
| 每拍字节 | 16 B（`awsize=3'b100`） |
| 地址对齐 | 16 B（低 4 位为 0） |
| `ui_clk` | 100 MHz |
| 复位 | `aresetn` 低有效 |

**ILA 探针速查（96 bit）**

| 位段 | 含义 |
|---|---|
| [95:80] / [79:64] / [63:48] / [47:32] | 读地址 / 读数据 / 写数据 / 写地址（各低 16 位） |
| [31:27] | 保留 |
| [26] / [25] / [24] | `aresetn` / `ui_clk_sync_rst` / `mmcm_locked` |
| [23:20] | 读错误 / 写错误 / 数据不符 / 命令错误 |
| [19] / [18] | `rlast` / `wlast` |
| [17:15] | `r_hs` / `rready` / `rvalid` |
| [14:12] | `ar_hs` / `arready` / `arvalid` |
| [11:9] | `b_hs` / `bready` / `bvalid` |
| [8:6] | `w_hs` / `wready` / `wvalid` |
| [5:3] | `aw_hs` / `awready` / `awvalid` |
| [2] / [1] / [0] | `test_cmptd` / `tg_compare_error` / `init_calib_complete` |

**本分支实测关键数字**

| 量 | 数值 |
|---|---|
| 窗口内 AW / W / B / AR / R | 8 / 1513 / 9 / 2 / 55 |
| 突发拍数（窗口内 9 笔写） | 106（截断）, 253, 249, 241, 225, 193, 130, 39, 77 |
| WLAST → B 延迟 | 恒为 2 拍 |
| 窗口写方向有效带宽 | ≈ 1.18 GB/s（2048 拍窗口，占峰值 ≈73.9%） |
| 理论峰值带宽 | 1.6 GB/s |
| 时序 | WNS +0.960 ns，WHS +0.053 ns |
