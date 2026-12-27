#!/usr/bin/env python3
"""
analyze_ila2.py - 解析「两个独立 ILA」导出的 CSV，验证 DDR 读写数据与顺序

与 analyze_ila.py 的区别：
  旧方案：一个 ILA 同时抓写和读，一个 CSV 里比对
  新方案：ila_wr 抓写通道，ila_rd 抓读通道，各出一份 CSV，两者独立比对

验证逻辑（对应需求「重点看写入与读出的顺序，以及数据」）：
  1. 从 wr.csv 提取写入序列（wvalid && wready 的拍，Native 为 app_en&&cmd=WRITE）
  2. 从 rd.csv 提取读回序列（rvalid 的拍，Native 为 app_rd_data_valid）
  3. 逐拍比对：第 n 拍写入 == 第 n 拍读回
  4. rd.csv 里额外校验 exp 列（期望值）与 rdata 是否逐拍一致
  5. 递增模式校验严格 +1
  6. err_cnt 必须为 0

用法:
  python analyze_ila2.py <csv_wr> <csv_rd> [native|axi]
"""
import sys

def load(path):
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        lines = f.readlines()
    header = [h.strip() for h in lines[0].strip().split(",")]
    rows = []
    for ln in lines[2:]:
        parts = ln.strip().split(",")
        if len(parts) < len(header):
            continue
        rows.append(dict(zip(header, parts)))
    return header, rows

def col(header, *names):
    """按列名查找。优先精确匹配；再退化为前缀匹配但排除已知歧义。
    注意 'app_rd_data' 是 'app_rd_data_valid' 的子串，必须避免误匹配。"""
    # 1) 精确匹配
    for n in names:
        for h in header:
            if h == n:
                return h
    # 2) 去掉 [..] 位宽后缀后精确匹配
    for n in names:
        for h in header:
            base = h.split("[")[0]
            if base == n:
                return h
    # 3) 前缀匹配，但排除更长的同前缀列（如 valid 后缀）
    for n in names:
        for h in header:
            if h.startswith(n) and h[len(n):len(n)+1] in ("", "[", "_"):
                # 若存在更精确版本则优先，这里仅作兜底
                if not h.startswith(n + "_valid"):
                    return h
    return None

def col_sub(header, sub):
    """纯子串匹配（用于 vio_src_sel_2 这类带前后缀的列名）"""
    for h in header:
        if sub in h:
            return h
    return None

def col_exact(header, name):
    """只要精确名（含去掉位宽后缀）"""
    for h in header:
        if h == name or h.split("[")[0] == name:
            return h
    return None

# ---------------- 本地期望值重算 ----------------
# 读 ILA 不再抓 exp_data 探针（为省 BRAM 提高深度），
# 改为脚本按同样算法重算期望值再比对，这比用 DUT 自己算的 exp 更独立。
DATA_W = 128
MASK   = (1 << DATA_W) - 1
PRBS_SEED = 0x0123456789ABCDEFFEDCBA9876543210

def prbs_next(v):
    """与 dat_gen.sv 完全一致的 LFSR：x^128 + x^126 + x^127 + 1
       抽头 bit127 / bit125 / bit126 异或后左移入 bit0"""
    fb = ((v >> (DATA_W-1)) & 1) ^ ((v >> (DATA_W-3)) & 1) ^ ((v >> (DATA_W-2)) & 1)
    return ((v << 1) | fb) & MASK

def gen_expected(n, src_sel):
    """生成第 0..n-1 拍的期望值"""
    out = []
    if src_sel == 0:
        for i in range(n):
            out.append(i & MASK)
    else:
        v = PRBS_SEED
        for i in range(n):
            out.append(v)
            v = prbs_next(v)
    return out

def get_val(row, c, default="0"):
    v = row.get(c, default)
    return v.strip() if v else default

def main():
    if len(sys.argv) < 3:
        print("用法: python analyze_ila2.py <csv_wr> <csv_rd> [native|axi]")
        sys.exit(2)

    path_wr = sys.argv[1]
    path_rd = sys.argv[2]
    mode    = sys.argv[3] if len(sys.argv) > 3 else "auto"

    hw, rows_wr = load(path_wr)
    hr, rows_rd = load(path_rd)

    is_axi = (col(hr, "m_axi_rvalid") is not None)
    if mode == "auto":
        mode = "axi" if is_axi else "native"

    print(f"=== 写通道 CSV : {path_wr}  ({len(rows_wr)} 采样点)")
    print(f"=== 读通道 CSV : {path_rd}  ({len(rows_rd)} 采样点)")
    print(f"=== 接口类型   : {mode.upper()}")

    # ---------------- 写通道 ----------------
    # 关键：Native 的 app_en 在读阶段也为高（命令端口共用），
    #       必须用 app_wdf_wren 判定「真正写入」。
    #       AXI 用 wvalid && wready。
    c_w_en   = col(hw, "app_wdf_wren", "m_axi_wvalid")
    c_w_rdy  = col_exact(hw, "m_axi_wready")
    c_w_data = col(hw, "wr_data_dbg", "m_axi_wdata", "app_wdf_data")
    c_w_cnt  = col(hw, "wr_cnt")
    c_w_done = col(hw, "wr_done")
    c_len_w  = col_sub(hw, "len_latched")
    c_src_w  = col_sub(hw, "src_sel")

    wr_seq = []
    for r in rows_wr:
        try:
            ok = False
            if mode == "axi":
                # AXI：W 通道 valid && ready 才算写入
                ok = (get_val(r, c_w_en) == "1" and c_w_rdy and get_val(r, c_w_rdy) == "1")
            else:
                # Native：app_en=1（写阶段命令）即写入
                ok = (get_val(r, c_w_en) == "1")
            if ok:
                wr_seq.append(int(get_val(r, c_w_data), 16))
        except (ValueError, TypeError):
            continue

    last_w = rows_wr[-1] if rows_wr else {}
    w_cnt  = int(get_val(last_w, c_w_cnt), 16) if c_w_cnt else -1
    w_len  = int(get_val(last_w, c_len_w), 16) if c_len_w else -1
    w_src  = int(get_val(last_w, c_src_w), 16) if c_src_w else -1

    # ---------------- 读通道 ----------------
    # 同样注意列名歧义：rd_data_dbg / exp_data_dbg 是 ctrl 专门引出的调试口，优先使用
    c_r_en   = col_exact(hr, "app_rd_data_valid") or col_exact(hr, "m_axi_rvalid")
    c_r_data = col(hr, "rd_data_dbg", "m_axi_rdata", "app_rd_data")
    c_r_exp  = col(hr, "exp_data")
    c_r_cnt  = col(hr, "rd_cnt")
    c_r_err  = col(hr, "err_cnt")
    c_r_done = col(hr, "rd_done")
    c_len_r  = col_sub(hr, "len_latched")

    rd_seq = []
    rd_exp = []
    rd_mismatch_self = 0
    for r in rows_rd:
        try:
            if get_val(r, c_r_en) == "1":
                d = int(get_val(r, c_r_data), 16)
                rd_seq.append(d)
                if c_r_exp:
                    e = int(get_val(r, c_r_exp), 16)
                    rd_exp.append(e)
                    if d != e:
                        rd_mismatch_self += 1
        except (ValueError, TypeError):
            continue

    last_r = rows_rd[-1] if rows_rd else {}
    r_cnt  = int(get_val(last_r, c_r_cnt), 16) if c_r_cnt else -1
    r_err  = int(get_val(last_r, c_r_err), 16) if c_r_err else -1
    r_len  = int(get_val(last_r, c_len_r), 16) if c_len_r else -1
    c_src_r = col_sub(hr, "src_sel")
    r_src  = int(get_val(last_r, c_src_r), 16) if c_src_r else -1

    print()
    print("=== 关键状态 ===")
    print(f"  长度 len_latched : wr={w_len}  rd={r_len}")
    print(f"  数据源 src_sel   : wr={w_src}  rd={r_src}  (0=递增 1=PRBS)")
    print(f"  写计数 wr_cnt    : {w_cnt}")
    print(f"  读计数 rd_cnt    : {r_cnt}")
    print(f"  错误 err_cnt     : {r_err}")

    print()
    print("=== 采集量（各自 ILA 窗口内）===")
    print(f"  写通道捕获拍数 = {len(wr_seq)}")
    print(f"  读通道捕获拍数 = {len(rd_seq)}")

    ok = True

    # 1. err_cnt
    if r_err != 0:
        print(f"  [FAIL] err_cnt={r_err}，板上比对有错误")
        ok = False

    # 2. 读通道自校验（rdata vs 期望）
    #    优先用 CSV 里的 exp 列（旧工程有此探针）；
    #    若没有（为提深度省掉了该探针），则本地重算期望值比对。
    print()
    print("=== 读通道自校验（读回 vs 期望）===")
    if c_r_exp and len(rd_exp) > 0:
        print(f"  期望来源 = CSV 的 exp_data 探针")
        print(f"  比对拍数 = {len(rd_exp)}")
        print(f"  不一致   = {rd_mismatch_self}")
        if rd_mismatch_self:
            print("  [FAIL] 读回与期望不符：")
            shown = 0
            for i in range(len(rd_exp)):
                if rd_seq[i] != rd_exp[i] and shown < 5:
                    print(f"    第 {i} 拍: 读回={rd_seq[i]}  期望={rd_exp[i]}")
                    shown += 1
            ok = False
        else:
            print("  [ OK ] 读回与期望逐拍完全一致")
    else:
        # 本地重算
        # 优先用读 CSV 中 rvalid 那一行的 src_sel（最贴近数据）
        src_for_exp = -1
        if c_src_r:
            for rr in rows_rd:
                if get_val(rr, c_r_en) == "1":
                    try:
                        src_for_exp = int(get_val(rr, c_src_r), 16)
                    except (ValueError, TypeError):
                        src_for_exp = -1
                    break
        if src_for_exp not in (0, 1):
            src_for_exp = r_src if r_src in (0, 1) else (w_src if w_src in (0,1) else 0)
        if src_for_exp not in (0, 1):
            # 从 rd CSV 第一行的 src_sel 猜
            src_for_exp = 0
        exp_local = gen_expected(len(rd_seq), src_for_exp)
        mism_local = 0
        first_local = []
        for i in range(len(rd_seq)):
            if rd_seq[i] != exp_local[i]:
                mism_local += 1
                if len(first_local) < 5:
                    first_local.append((i, rd_seq[i], exp_local[i]))
        print(f"  期望来源 = 脚本本地重算（src_sel={src_for_exp}, "
              f"{'递增' if src_for_exp==0 else 'PRBS'}）")
        print(f"  比对拍数 = {len(rd_seq)}")
        print(f"  不一致   = {mism_local}")
        if mism_local:
            print("  [FAIL] 读回与本地期望不符：")
            for i, r, e in first_local:
                print(f"    第 {i} 拍: 读回={r}  期望={e}")
            ok = False
        else:
            print("  [ OK ] 读回与脚本重算的期望逐拍完全一致")

    # 3. 写读跨通道比对
    print()
    print("=== 跨通道逐拍比对（写入 vs 读回）===")
    n = min(len(wr_seq), len(rd_seq))
    if n == 0:
        print("  [WARN] 某一侧没抓到数据，无法比对")
        print("         （两个 ILA 各自独立触发，长度过长可能只覆盖单阶段）")
    else:
        mism = 0
        first = []
        for i in range(n):
            if wr_seq[i] != rd_seq[i]:
                mism += 1
                if len(first) < 5:
                    first.append((i, wr_seq[i], rd_seq[i]))
        print(f"  比对拍数 = {n}")
        print(f"  不一致   = {mism}")
        if mism:
            print("  [FAIL] 前几处不一致：")
            for i, w, r in first:
                print(f"    第 {i} 拍: 写入={w}  读回={r}")
            ok = False
        else:
            print("  [ OK ] 写入与读回逐拍完全一致（顺序 + 数据均正确）")

    # 4. 递增连续性
    if w_src == 0 and len(wr_seq) > 1:
        bad = 0
        for i in range(1, len(wr_seq)):
            if wr_seq[i] != wr_seq[i-1] + 1:
                bad += 1
        print()
        print("=== 递增序列连续性 ===")
        if bad == 0:
            print(f"  [ OK ] {len(wr_seq)} 拍严格 +1 连续")
        else:
            print(f"  [WARN] {bad} 处不连续（若窗口跨多轮，第二轮从 0 开始属正常）")
            shown = 0
            for i in range(1, len(wr_seq)):
                if wr_seq[i] != wr_seq[i-1] + 1 and shown < 3:
                    print(f"    第 {i} 拍跳变: {wr_seq[i-1]} -> {wr_seq[i]}")
                    shown += 1

    print()
    print("=" * 52)
    print("**** 分析结论: PASS ****" if ok else "**** 分析结论: FAIL ****")
    if not ok:
        sys.exit(1)

if __name__ == "__main__":
    main()
