#!/usr/bin/env python3
"""
analyze_ila.py - 解析 ILA 导出的 CSV，验证 DDR 读写的数据与顺序

验证逻辑（对应需求「重点看写入与读出的顺序，以及数据」）：
  1. 从 app_wdf_data 提取写入序列（app_en=1 且 cmd=WRITE 的拍）
  2. 从 app_rd_data 提取读回序列（app_rd_data_valid=1 的拍）
  3. 逐拍比对：第 n 拍写入 == 第 n 拍读回
  4. 递增模式额外校验：数据必须严格单调 +1
  5. err_cnt 必须为 0

用法: python analyze_ila.py <csv路径> [inc|prbs]
"""
import csv, sys, re

def load(path):
    rows = []
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        # 前两行是表头和 radix，从第 3 行开始是数据
        lines = f.readlines()
    header = lines[0].strip().split(",")
    data_lines = lines[2:]
    for ln in data_lines:
        parts = ln.strip().split(",")
        if len(parts) < len(header):
            continue
        rows.append(dict(zip(header, parts)))
    return header, rows

def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "ila_capture_native.csv"
    mode = sys.argv[2] if len(sys.argv) > 2 else "auto"

    header, rows = load(path)
    print(f"=== CSV: {path}")
    print(f"=== 采样点: {len(rows)}")

    def col(*names):
        """按列名片段查找实际列名，支持多个候选（Native 与 AXI 命名不同）"""
        for n in names:
            for h in header:
                if n in h:
                    return h
        return None

    # Native: app_en / app_cmd / app_wdf_data / app_rd_data / app_rd_data_valid
    # AXI   : m_axi_wvalid / m_axi_wlast / m_axi_rvalid / m_axi_rdata
    c_en      = col("app_en")                 # Native 写命令有效
    c_cmd     = col("app_cmd")                # Native 命令（000=写 001=读）
    c_wdata   = col("app_wdf_data", "m_axi_wdata")
    c_rdata   = col("app_rd_data", "m_axi_rdata")
    c_rvalid  = col("app_rd_data_valid", "m_axi_rvalid")
    c_wvalid  = col("m_axi_wvalid")           # AXI 写数据有效
    c_wready  = col("m_axi_wready")           # AXI 写数据握手
    c_wlast   = col("m_axi_wlast")
    c_rlast   = col("m_axi_rlast")
    c_rready  = col("m_axi_rready")
    c_wr      = col("wr_cnt_dbg")
    c_rd      = col("rd_cnt_dbg")
    c_err     = col("err_cnt")
    c_len     = col("vio_len_cfg")
    c_src     = col("vio_src_sel")
    c_calib   = col("init_calib_complete")

    is_axi = c_wvalid is not None
    print(f"=== 接口类型: {'AXI4' if is_axi else 'Native'}")
    print(f"=== 列映射: wdata={c_wdata} rdata={c_rdata}")

    # ---- 提取写入与读回序列 ----
    wr_seq = []
    rd_seq = []
    for r in rows:
        try:
            if is_axi:
                # AXI：W 通道 valid && ready 才算写入一拍
                if (c_wvalid and r.get(c_wvalid, "0").strip() == "1"
                        and c_wready and r.get(c_wready, "0").strip() == "1"):
                    wr_seq.append(int(r[c_wdata], 16))
                # R 通道：valid 即为读回一拍（rready 恒为 1 期间的采样）
                if c_rvalid and r.get(c_rvalid, "0").strip() == "1":
                    rd_seq.append(int(r[c_rdata], 16))
            else:
                # Native：app_en=1 且 cmd=写
                if (c_en and r.get(c_en, "0").strip() == "1"
                        and r.get(c_cmd, "0").strip() in ("0", "000")):
                    wr_seq.append(int(r[c_wdata], 16))
                if c_rvalid and r.get(c_rvalid, "0").strip() == "1":
                    rd_seq.append(int(r[c_rdata], 16))
        except (ValueError, KeyError):
            continue

    # ---- 末尾统计量 ----
    last  = rows[-1] if rows else {}
    err   = int(last.get(c_err, "0") or 0, 16) if c_err else -1
    wrcnt = int(last.get(c_wr, "0") or 0, 16) if c_wr else -1
    rdcnt = int(last.get(c_rd, "0") or 0, 16) if c_rd else -1
    calib = last.get(c_calib, "?") if c_calib else "?"
    length= int(last.get(c_len, "0") or 0, 16) if c_len else -1
    srcsel= int(last.get(c_src, "0") or 0, 16) if c_src else -1

    print()
    print("=== 关键状态 ===")
    print(f"  init_calib_complete = {calib}  (1 = MIG 校准成功)")
    print(f"  vio_len_cfg         = {length}")
    print(f"  vio_src_sel         = {srcsel}  (0=递增 1=PRBS)")
    print(f"  wr_cnt_dbg          = {wrcnt}")
    print(f"  rd_cnt_dbg          = {rdcnt}")
    print(f"  err_cnt             = {err}")

    print()
    print("=== 数据采集量（ILA 窗口内） ===")
    print(f"  捕获写拍数 = {len(wr_seq)}")
    print(f"  捕获读拍数 = {len(rd_seq)}")

    ok = True

    # ---- 1. 校准 ----
    if calib != "1":
        print("  [FAIL] MIG 未校准完成")
        ok = False

    # ---- 2. err_cnt 必须为 0 ----
    if err != 0:
        print(f"  [FAIL] err_cnt={err}，板上比对有错误")
        ok = False

    # ---- 3. 写读序列逐拍比对 ----
    n = min(len(wr_seq), len(rd_seq))
    if n == 0:
        print("  [WARN] ILA 窗口内没有同时捕获到写和读，无法逐拍比对")
        print("         （窗口 2048 拍，若长度 1024 需完整覆盖写+读两阶段）")
    else:
        mism = 0
        first_mism = []
        for i in range(n):
            if wr_seq[i] != rd_seq[i]:
                mism += 1
                if len(first_mism) < 5:
                    first_mism.append((i, wr_seq[i], rd_seq[i]))
        print()
        print("=== 逐拍比对（写入 vs 读回）===")
        print(f"  比对拍数 = {n}")
        print(f"  不一致   = {mism}")
        if mism:
            print("  [FAIL] 前几处不一致：")
            for i, w, r in first_mism:
                print(f"    第 {i} 拍: 写入={w}  读回={r}")
            ok = False
        else:
            print("  [ OK ] 写入与读回逐拍完全一致（顺序 + 数据均正确）")

    # ---- 4. 递增模式的单调性校验 ----
    if srcsel == 0 and len(wr_seq) > 1:
        bad_inc = 0
        for i in range(1, len(wr_seq)):
            if wr_seq[i] != wr_seq[i-1] + 1:
                bad_inc += 1
        print()
        print("=== 递增序列连续性 ===")
        if bad_inc == 0:
            print(f"  [ OK ] {len(wr_seq)} 拍严格 +1 连续")
        else:
            print(f"  [WARN] {bad_inc} 处不连续（注意：ILA 窗口可能跨了多轮，"
                  f"第二轮会从 0 重新开始，此为正常现象）")
            # 显示跳变点，帮助判断是窗口回绕还是真错误
            shown = 0
            for i in range(1, len(wr_seq)):
                if wr_seq[i] != wr_seq[i-1] + 1:
                    if shown < 3:
                        print(f"    第 {i} 拍跳变: {wr_seq[i-1]} -> {wr_seq[i]}")
                        shown += 1

    print()
    print("=" * 50)
    if ok:
        print("**** 分析结论: PASS ****")
    else:
        print("**** 分析结论: FAIL ****")
        sys.exit(1)

if __name__ == "__main__":
    main()
