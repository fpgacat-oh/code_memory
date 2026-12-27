# DDR_TOP —— 统一数据源 + Native/AXI 双接口 DDR3L 读写验证工程

> 开发板：米联客 MLK-F9P-CA05-35T（XC7A35T-2FGG484I）
> 工具：Vivado 2020.2
> 颗粒：GDP1BFLM（兼容模型 `MT41K128M16XX-15E`，x16，2Gb，1.35V）
> 与现有工程的关系：**完全独立新建**，未修改 `../DDR`、`../DDR_AXI`、`../DDR_AXI_INC` 任何文件

---

## 1. 设计目标

核心思想是**把「数据源」与「DDR 接口」彻底解耦**：

```
                    VIO
        ┌────────────┼────────────┐
        ↓            ↓            ↓
    en（使能）   src_sel       len_cfg
        │       (递增/PRBS)      │
        └────────────┼────────────┘
                     ↓
            ┌─────────────────┐
            │  *_ctrl.sv      │  流程协调（状态机 + 长度锁存）
            └─────────────────┘
              ┌──────┴──────┐
              ↓             ↓
      ┌──────────────┐ ┌──────────────┐
      │ *_wr.sv      │ │ *_rd.sv      │
      │ 写通道       │ │ 读通道       │
      │ + dat_gen    │ │ + 期望值比对 │
      └──────────────┘ └──────────────┘
              ↓             ↓
        app_wdf_*       app_rd_*        （native）
        aw/w/b          ar/r            （axi）
              ↓             ↓
         ┌────────┴────────┐
         ↓                 ↓
      ILA_wr            ILA_rd        ← 读写各一个独立 ILA
```

**读写通道彻底分离**：`*_wr.sv` 与 `*_rd.sv` 是两个独立模块文件（均为 `.sv`），
互不依赖；`*_ctrl.sv` 只做流程协调与端口仲裁。这样每个通道都能被独立的 ILA 抓取。

**「数据端无脑接任何 DDR」的实现方式**：
`dat_gen` 输出标准 valid/ready 流式接口，下游适配层负责翻译成具体 DDR 协议。
换接口时 `dat_gen` 一行不用改 —— 两个工程用的是**同一份 `dat_gen.sv`**（逐字节相同）。

---

## 2. 目录结构

```
DDR_TOP/
├── shared/
│   ├── dat_gen.sv              ★ 共享数据源（两工程 md5 相同）
│   └── tb_dat_gen.sv           单元自检（9 用例）
│
├── native/                     ← 工程① Native 接口
│   ├── rtl/
│   │   ├── dat_gen.sv          数据源（同 shared）
│   │   ├── ddr_native_wr.sv    ★ 写通道（独立模块）
│   │   ├── ddr_native_rd.sv    ★ 读通道（独立模块）
│   │   ├── ddr_native_ctrl.sv  协调器（状态机 + 端口仲裁）
│   │   └── ddr_native_top.sv   板级顶层（VIO + ILA_wr + ILA_rd）
│   ├── xdc/                    clk/rst/LED
│   ├── scripts/                build / impl / hw_capture / analyze_ila2.py
│   ├── sim/tb_native_ctrl.sv   全流程仿真（8 用例）
│   └── xpr/                    → ddr_native_top.bit
│
└── axi/                        ← 工程② AXI4 接口
    ├── mig_7series_0.prj       PortInterface=AXI
    ├── rtl/
    │   ├── dat_gen.sv          一字未改
    │   ├── ddr_axi_wr.sv       ★ 写通道（AW/W/B）
    │   ├── ddr_axi_rd.sv       ★ 读通道（AR/R）
    │   ├── ddr_axi_ctrl.sv     协调器
    │   └── ddr_axi_top.sv
    ├── xdc/  scripts/  sim/tb_axi_ctrl.sv（9 用例）
    └── xpr/                    → ddr_axi_top.bit
                                （工程名 ddr_top_axi_v2，因旧目录被锁改名重建）
```

---

## 3. dat_gen 模块规格

### 端口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---|---|
| `clk` / `rst_n` | in | 1 | ui_clk / 低有效复位 |
| `src_sel` | in | 1 | 0=递增数，1=PRBS |
| `len_cfg` | in | 16 | 目标长度 |
| `gen_en` | in | 1 | 单拍脉冲，启动一组并锁存长度 |
| `dout_rdy` | in | 1 | 下游已接收（valid/ready 握手） |
| `data_out` | out | 128 | 当前拍数据 |
| `dout_vld` | out | 1 | 数据有效 |
| `data_length` | out | 16 | 本组长度（锁存值） |
| `data_last` | out | 1 | 本组最后一拍 |

### 行为

- **递增模式**：每组从 0 开始，每拍 +1，128bit 全宽
- **PRBS 模式**：128bit LFSR，多项式 x¹²⁸+x¹²⁶+x¹²⁷+1，
  种子 `0x0123456789ABCDEFFEDCBA9876543210`，每组重置
- **长度 clamp**：向下取整到 8 的倍数，限幅 `[8, 1024]`
- **握手**：`fire = dout_vld && dout_rdy`，只有 fire 才推进计数，
  因此 MIG 随机停顿也不会丢拍/错位

---

## 4. 测试流程

```
en 上升沿
   ↓
写阶段：连续写 data_length 拍
   ↓
读阶段：从同一地址全部读回 data_length 拍
   ↓
逐拍比对（顺序 + 数据）
   ↓
pass/fail 锁存，等待下一次 en 上升沿
```

**校验重点**（按需求）：写入与读出的**顺序**，以及**数据本身**。
第 n 拍写入的必须等于第 n 拍读出的。

---

## 5. 两种接口的差异（只有适配层不同）

| 项目 | Native | AXI4 |
|---|---|---|
| MIG 用户接口 | `app_addr/app_en/app_wdf_*` | `s_axi_aw/w/b/ar/r` 五通道 |
| 写握手条件 | `app_rdy && app_wdf_rdy` 同时有效 | `awvalid&&awready`、`wvalid&&wready` 独立 |
| 地址 | `app_addr[27:0]`，BL8 步长 8 | 字节地址，每拍 +16 |
| Burst 限制 | 无 | **单次 ≤256 拍**，1024 拍自动拆 4 个 burst |
| 读回方式 | `app_rd_data_valid` | `rvalid && rready` |

**关键坑位（都已处理）**：
1. Native 写握手必须 `app_rdy && app_wdf_rdy` 同时有效，否则命令被采走而数据没进 FIFO
2. AXI `awlen/arlen = 拍数-1`，256 拍时为 255
3. AXI 读取满判断要用 `total_rd + 1 >= len`（rlast 那拍 total_rd 尚未累加，否则多发一个 burst）
4. AXI MIG 必须连接 `aresetn` 和 `app_sr_req/app_ref_req/app_zq_req`，
   漏连会导致 opt_design 报 `[Opt 31-67] LUT missing connection`
5. 读侧期望值不用第二个 dat_gen（valid 无法与 rd_valid 对齐），
   改为按已收拍数直接算出，保证严格同拍

---

## 6. 验证结果（读写拆分 + 双 ILA 版）

### 6.1 仿真（xsim）

| 工程 | 用例数 | 结果 | 覆盖内容 |
|---|---|---|---|
| `dat_gen` 单元 | 9 | **PASS** | 递增/PRBS、长度 clamp、随机反压 |
| Native 控制器 | 8 | **PASS** | 1024/64/8/96 拍、双数据源、背压、重入 |
| AXI 控制器 | 9 | **PASS** | 1024(4 burst)/512/300(256+44)/96/8、双源、背压、重入 |

读写拆分重构后回归验证：**两个工程全部用例仍 PASS**，无功能退化。

### 6.2 实现

| 工程 | 时序违例 | LUT | BRAM | bitstream |
|---|---|---|---|---|
| native | 0 | 42.2% | 30% | ✅ |
| axi | 0 | 45.3% | 32% | ✅ |

> 拆成两个 ILA 并把深度从 2048 降到 1024 后，BRAM 从 40% 降到 30~32%，
> 资源反而更省（每个 ILA 只需装单个通道的数据）。

### 6.3 上板（双 ILA 各自独立抓取）

写通道用 `ILA_wr`（触发 `wr_trig`），读通道用 `ILA_rd`（触发 `rd_trig`），
两个 ILA 同时布防、各自记录、分别导出 CSV。

| 工程 | 数据源 | 长度 | err_cnt | 写/读拍数 | 读回 vs 期望 | 写入 vs 读回 | 结论 |
|---|---|---|---|---|---|---|---|
| native | 递增 | 1024 | 0 | 1024/1024 | 零差异 | **零差异** | **PASS** |
| native | PRBS | 1024 | 0 | 1024/1024 | 零差异 | **零差异** | **PASS** |
| axi | 递增 | 1024 | 0 | 1024/1024 | 零差异 | **零差异** | **PASS** |
| axi | PRBS | 1024 | 0 | 1024/1024 | 零差异 | **零差异** | **PASS** |

**三重验证**：
1. **板上实时比对**：`err_cnt = 0`
2. **读通道自校验**：CSV 里 `rd_data` 与 `exp_data` 逐拍一致
3. **跨通道比对**：`ILA_wr` 的写入序列 与 `ILA_rd` 的读回序列 逐拍一致

第 3 项是最强的证据 —— 两份 CSV 来自**两个独立 ILA、两个独立触发**，
能逐拍对上说明数据在 DDR 里确实按写入顺序正确保存和取回。

## 7. 复现步骤

```bash
# ---- Native ----
cd DDR_TOP/native/scripts
vivado -mode batch -source build_native.tcl      # 建工程 + clk_wiz/MIG/VIO/ILA_wr/ILA_rd
vivado -mode batch -source run_impl.tcl          # 综合+实现+bit
vivado -mode batch -source hw_capture.tcl -tclargs native 0 256   # 递增，导出双 CSV
python analyze_ila2.py ../sim/ila_capture_native_wr.csv \
                        ../sim/ila_capture_native_rd.csv native
vivado -mode batch -source hw_capture.tcl -tclargs native 1 256   # PRBS
python analyze_ila2.py ../sim/ila_capture_native_wr.csv \
                        ../sim/ila_capture_native_rd.csv native

# ---- AXI ----
cd DDR_TOP/axi/scripts
python gen_axi_prj.py                            # 生成 AXI 版 prj
vivado -mode batch -source build_axi.tcl
vivado -mode batch -source run_impl.tcl
vivado -mode batch -source hw_capture.tcl -tclargs axi 0 256
python analyze_ila2.py ../sim/ila_capture_axi_wr.csv \
                        ../sim/ila_capture_axi_rd.csv axi
```

### VIO 控制字

| 探针 | 作用 | 取值 |
|---|---|---|
| `vio_en` | 使能 | 上升沿触发一轮（0→1→0） |
| `vio_src_sel` | 数据源 | 0=递增，1=PRBS |
| `vio_len_cfg` | 长度 | 8~1024，非 8 倍数自动向下取整 |

### LED 指示

| LED | 管脚 | 含义 |
|---|---|---|
| led_pass | E21 | 校验通过 |
| led_fail | D21 | 校验失败 |
| led_busy | E22 | 测试进行中 |
| led_calib | F21 | MIG 校准完成 |

### 两个 ILA 的探针分配

**ILA_wr（深度 1024）**

| probe | 信号 | 位宽 |
|---|---|---|
| 0 | wr_trig | 1 |
| 1 | vio_src_sel | 1 |
| 2 | len_latched | 16 |
| 3 | app_en / awvalid | 1 |
| 4 | app_wdf_wren / awready | 1 |
| 5 | app_addr / awaddr | 28 / 32 |
| 6 | wvalid(AXI) | 1 |
| 7 | wready(AXI) | 1 |
| 8 | wlast(AXI) | 1 |
| 9 | wr_data | 128 |
| 10 | wr_cnt | 16 |
| 11 | wr_done | 1 |

**ILA_rd（深度 1024）**

| probe | 信号 | 位宽 |
|---|---|---|
| 0 | rd_trig | 1 |
| 1 | vio_src_sel | 1 |
| 2 | len_latched | 16 |
| 3 | app_en / arvalid | 1 |
| 4 | app_rdy / arready | 1 |
| 5 | app_addr / araddr | 28 / 32 |
| 6 | rd_data | 128 |
| 7 | exp_data | 128 |
| 8 | rd_valid / rvalid | 1 |
| 9 | rd_cnt | 16 |
| 10 | err_cnt | 16 |
| 11/12 | rd_done | 1 |

## 8. MIG 配置来源

两个工程共用同一套 DDR3L 参数（颗粒/时序/管脚/电平），仅 `PortInterface` 不同：

| 项目 | native | axi |
|---|---|---|
| prj 文件 | 复用 `../../DDR/ip/mig_7series_0/mig_7series_0.prj` | `axi/mig_7series_0.prj`（由脚本生成） |
| PortInterface | NATIVE | AXI |
| System_Control | 3 个 No connect | 空（AXI 模式无需） |
| 其余参数 | 完全相同 | 完全相同 |

> AXI 版 prj 由 `gen_axi_prj.py` 从 native 干净版生成，
> 只改 `PortInterface` 和清空 `System_Control` 两处，
> 已修正历史遗留的 `T_DCI` 和 `reset_n=LVCMOS12` 问题。
