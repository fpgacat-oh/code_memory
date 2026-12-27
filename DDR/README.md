# DDR3L 递增数读写测试工程（纯 RTL）

## 1. 工程概述

本工程在米联客 **MLK-F9P-CA05-35T** 开发板上，使用 **XC7A35T-2FGG484I** FPGA，
通过 Xilinx **MIG 7-series IP 核**驱动板载 DDR3L SDRAM，实现递增数的写入与读回校验。

- 用户逻辑全部采用**纯 RTL（Verilog）**编写，未使用 HLS / Block Design。
- **写通道与读通道相互独立**，各自为独立状态机模块。
- 测试数据为**递增数**，写通道产生、读通道校验。

## 2. 硬件平台

| 项目 | 参数 |
|------|------|
| FPGA | Xilinx Artix-7 XC7A35T-2FGG484I |
| DDR3L | GigaDevice GDP1BFLM-CB，单颗（U11），x16，2Gb，1.35V |
| DDR3L 速率 | 400MHz DDR（800Mbps），4:1 → 用户时钟 100MHz |
| 系统时钟 | 50MHz，FPGA 管脚 H4 |
| 复位 | KEY1，FPGA 管脚 R14，低有效 |
| LED | LED1=E21(pass)，LED2=D21(fail)，LED3=E22(busy) |

> 说明：原理图标注 35T 版本**不贴 U12**，因此本工程按**单颗 x16**（16 位数据总线）配置。
> GDP1BFLM-CB 不在 MIG 器件库中，选用时序/容量/电压兼容的 **MT41K128M16XX-15E**
> （2Gb x16，1.35V DDR3L）作为 MIG 器件模型。

## 3. 目录结构

```
DDR/
├── rtl/                       # 【RTL 文件夹】全部用户 Verilog 源码
│   ├── ddr3_top.v             # 顶层：例化 MIG / clk_wiz / 各用户模块，主状态机
│   ├── inc_gen.v              # 递增数产生模块
│   ├── wr_channel.v           # 写通道状态机（独立）
│   ├── rd_channel.v           # 读通道状态机（独立）
│   └── data_check.v           # 读回数据校验模块
├── ip/                        # 【IP 文件夹】Vivado 生成的 IP 与 MIG 配置
│   ├── mig_7series_0/
│   │   └── mig_7series_0.prj  # MIG 配置文件（DDR3L x16 / 1.35V / 单端时钟）
│   ├── clk_wiz_0/              # 构建脚本生成：50MHz -> 200MHz
│   ├── ila_0/                  # 构建脚本生成：ILA 调试核
│   └── ...                     # Vivado 生成的 IP 实例目录
├── xpr/                       # 【工程文件夹】Vivado 工程及其全部生成物
│   ├── ddr.xpr                 # Vivado 工程文件
│   ├── ddr.cache/  ddr.hw/  ddr.ip_user_files/
│   └── ddr.runs/
│       └── impl_1/
│           ├── ddr3_top.bit    # bitstream
│           └── ddr3_top.ltx    # ILA 探针文件
├── xdc/
│   └── ddr3.xdc               # 系统时钟/复位/LED 约束（DDR3L 管脚由 MIG 自带 XDC 管理）
├── sim/
│   ├── tb_ddr3.v               # 仿真 testbench
│   ├── ila_capture.csv          # ILA 导出波形数据（最新一次抓取）
│   └── ila_capture_pass.csv     # 校验通过时的 CSV 快照
├── scripts/
│   ├── build_project.tcl       # 一键构建工程脚本（在 xpr/ 下创建工程）
│   ├── run_impl.tcl            # 综合/实现/生成 bitstream
│   ├── hw_capture_final_v5.tcl # 上板：下载 bit + ILA 抓取 + 导出 CSV
│   ├── analyze_ila.py          # CSV 波形解码与结论分析
│   ├── gen_mig_prj.py          # 生成 MIG .prj 配置文件的脚本
│   └── mig_template.prj        # MIG .prj 模板（来自官方示例）
└── README.md
```

## 4. 重建工程

使用 Vivado **2020.2**：

```bash
vivado -mode batch -source scripts/build_project.tcl
```

或在 Vivado Tcl 控制台：

```tcl
source scripts/build_project.tcl
```

脚本会在 `xpr/` 下重新创建 `ddr.xpr`、在 `ip/` 下生成 clk_wiz / MIG / ILA IP、添加 `rtl/` 源码与 `xdc/` 约束。
综合实现用 `vivado -mode batch -source scripts/run_impl.tcl`，产物在 `xpr/ddr.runs/impl_1/`。

若需修改 MIG 配置（容量/位宽/时钟等），编辑 `gen_mig_prj.py` 后运行：

```bash
python scripts/gen_mig_prj.py
```

## 5. 工作原理

1. **上电**：50MHz 时钟经 clk_wiz 倍频为 200MHz，作为 MIG 系统时钟；
   DDR3 初始化与校准完成后 `init_calib_complete` 拉高。
2. **写阶段**：主状态机启动写通道，`inc_gen` 产生递增数，
   `wr_channel` 通过 MIG 的 app 接口（命令 + 写数据双通道握手）写入 DDR3。
3. **读阶段**：写完成后启动读通道，`rd_channel` 通过 app 接口发出读命令并接收数据。
4. **校验**：`data_check` 用同源递增值逐一比对读回数据，结果由 LED 指示：
   - LED1 亮 = 校验通过；LED2 亮 = 校验失败；LED3 亮 = 测试进行中。

## 6. 关键参数（app 接口）

| 信号 | 位宽 | 说明 |
|------|------|------|
| app_addr | 28 | BANK_ROW_COLUMN 地址映射；BL8 每笔命令地址增量 **8**（低 3 位恒 0） |
| app_cmd | 3 | 000=写, 001=读 |
| app_wdf_data | 128 | x16 × 4:1 → 128bit 用户数据 |
| app_wdf_mask | 16 | 字节掩码 |
| app_rd_data | 128 | 读回数据 |

## 7. 上板验证结果（ILA 抓取 + CSV 分析）

### 7.1 验证方法

Vivado 2020.2 Hardware Manager，XC7A35T（JTAG `2510A59F427A`）：

```bash
vivado -mode batch -source scripts/hw_capture_final_v5.tcl
python scripts/analyze_ila.py
```

ILA 抓取命令序列（少了任一步都会导致 CSV 无数据）：

```tcl
run_hw_ila $ila
wait_on_hw_ila $ila
upload_hw_ila_data $ila          ;# 必须：把波形上传到 hw_ila_data 对象
write_hw_ila_data -csv_file $csv [lindex [get_hw_ila_data] 0]
```

`ila_0`：`probe0` = 128bit，深度 2048，采样时钟 `ui_clk`（100MHz），窗口约 20.5us。

### 7.2 probe0 位定义与 CSV 解析

| 位 | 信号 |
|----|------|
| [127:112] | `hb_cnt`（ui_clk 心跳，确认时钟运行） |
| [111:96] / [95:80] | `err_cnt` / `rd_cnt` |
| [79:48] / [47:16] | `app_wdf_data[31:0]` / `app_rd_data[31:0]` |
| [15:4] | `app_rd_data_valid`, `app_wdf_rdy`, `app_wdf_wren`, `app_rdy`, `app_en`, `wr_done`, `rd_done`, `wr_busy`, `rd_busy`, `init_calib_complete`, `led_pass`, `led_fail` |
| [3:1] | `app_cmd`（000=写, 001=读） |

### 7.3 最终数据结论

`sim/ila_capture_pass.csv`（2050 行 = 2 行表头 + 2048 个采样点，约 24 轮完整读写循环）：

- `init_calib_complete = 1`，MIG 初始化校准成功；
- `hb_cnt` 连续递增 2047 次，`ui_clk` 正常；
- 每轮：`app_en` 写命令 16 笔、读命令 16 笔，`app_rd_data_valid` 16 笔；
- **按轮分组：每轮写入序列 = 读回序列 = `0,1,2,...,15`，逐笔完全一致**（24 轮循环）；
  （全局序列因 ILA 抓取窗口起点存在循环相位偏移，直接首尾对齐比对不代表结果）
- `err_cnt` 恒为 0，`rd_cnt` 0→16，`led_pass=1`、`led_fail=0`。

> 2026-12-22 按 `rtl/ ip/ xpr/` 三文件夹重组后已重新跑 `build_project.tcl` → `run_impl.tcl`
> → `hw_capture_final_v5.tcl`，上板结果仍为通过；`sim/ila_capture_pass.csv` 为该次抓取快照。

**结论：DDR3L 递增数写入 → 读回 → 校验一致，上板测试通过。**

### 7.4 调试中定位并修复的关键问题

| 现象 | 根因 | 修复 |
|------|------|------|
| `get_hw_ilas` 返回空、debug hub 未检测到 | MIG `sys_rst` 为 **ACTIVE LOW**，代码取反后使其永久处于复位，`ui_clk` 停摆 | `.sys_rst(sys_rst_n_sync)` |
| 读通道永久 stall | 读命令计数 off-by-one，只发 15 个命令等第 16 个数据 | 组合 `app_en`，恰好 16 个读命令 |
| 读回数据错位 | `app_en` 寄存，第 16 个命令后仍多采一拍 → 17 个读命令 | 同上 |
| 写数据序列重复/跳变 | `inc_en` 寄存比地址递增晚一拍 | 写通道命令/数据/递增使能全部组合输出，同拍握手 |
| `err_cnt=16` 全错 | BL8 要求 `app_addr` 低 3 位恒 0，增量应为 **8**；原来设为 1 导致地址重叠 | `.INC_A(8)` |
| 仍然是全错 | `app_rdy` 有效而 `app_wdf_rdy` 无效时，命令被采走但写数据没进 FIFO，命令/数据错位 | 仅在 `app_rdy && app_wdf_rdy` 同时有效时拉高 `app_en` 与 `app_wdf_wren` |
| CSV 只有表头 | 缺 `upload_hw_ila_data`，或 `run_hw_ila` 后未 `wait_on_hw_ila` | 补齐命令序列 |

> 注：当前 `clk_wiz` 复位接 `1'b1`、MIG 复位来自内部同步复位（不依赖按键），
> 是为排除按键悬空/极性干扰而保留的诊断配置；功能与复位链已验证，如需按键复位
> 可将 `clk_wiz .resetn` 与 `sys_rst_n_sync` 恢复为与 `sys_rst_n` 相与。
