#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""解析 DDR_AXI_INC 的 ILA CSV（probe0[95:0]，深度 4096），
选取同一轮完整的 512 拍写序列与随后的 512 拍读序列进行对比。"""
import os
import sys

CSV = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sim', 'ila_capture.csv')
LEN = 512


def bit(x, n):
    return (x >> n) & 1


def find_ramp(vals, length, start=0):
    """在 vals[(sample,value)] 中找连续 length 个 0..length-1 的序列。"""
    if len(vals) < length:
        return None
    for i in range(start, len(vals) - length + 1):
        if all(vals[i + k][1] == k for k in range(length)):
            return i, i + length - 1
    return None


def main():
    path = os.path.abspath(CSV)
    if not os.path.exists(path):
        print('CSV not found:', path)
        return 1

    with open(path, encoding='utf-8', errors='ignore') as fh:
        lines = fh.read().splitlines()

    rows = []
    for line in lines[2:]:
        if not line.strip():
            continue
        p = line.split(',')
        if len(p) < 4:
            continue
        try:
            rows.append((int(p[0]), int(p[3], 16)))
        except ValueError:
            continue

    aw = [(s, v) for s, v in rows if bit(v, 17)]
    w = [(s, v) for s, v in rows if bit(v, 16)]
    b = [(s, v) for s, v in rows if bit(v, 20)]
    ar = [(s, v) for s, v in rows if bit(v, 18)]
    r = [(s, v) for s, v in rows if bit(v, 19)]
    wlast = [(s, v) for s, v in rows if bit(v, 16) and bit(v, 21)]
    rlast = [(s, v) for s, v in rows if bit(v, 19) and bit(v, 22)]

    calib = any(bit(v, 24) for _, v in rows)
    done = any(bit(v, 25) for _, v in rows)
    err = any(bit(v, 26) for _, v in rows)
    aresetn = all(bit(v, 23) for _, v in rows)

    wseq = [(s, (v >> 48) & 0xFFFF) for s, v in w]
    rseq = [(s, (v >> 64) & 0xFFFF) for s, v in r]

    wramp = find_ramp(wseq, LEN)
    rramp = None
    if wramp is not None:
        rstart = 0
        while rstart < len(rseq) and rseq[rstart][0] <= wseq[wramp[1]][0]:
            rstart += 1
        rramp = find_ramp(rseq, LEN, rstart)
    if rramp is None:
        rramp = find_ramp(rseq, LEN)

    print('CSV:', path)
    print('SAMPLES:', len(rows))
    print('calib=%d done_seen=%d err_flag=%d aresetn=%d' % (calib, done, err, aresetn))
    print('握手: AW=%d W=%d B=%d AR=%d R=%d' % (len(aw), len(w), len(b), len(ar), len(r)))
    print('gated WLAST=%d RLAST=%d' % (len(wlast), len(rlast)))

    if wramp is None or rramp is None:
        print('未找到完整的 512 拍递增序列')
        print('>>> 未通过：请检查 ILA 深度或数据规则')
        return 1

    ws, we = wramp
    rs, re = rramp
    wdata = [x[1] for x in wseq[ws:we + 1]]
    rdata = [x[1] for x in rseq[rs:re + 1]]
    mismatch = sum(1 for a, b_ in zip(wdata, rdata) if a != b_)
    maxdiff = max(abs(a - b_) for a, b_ in zip(wdata, rdata))

    print('完整写序列: 样本 %d..%d（%d 拍）' % (wseq[ws][0], wseq[we][0], LEN))
    print('完整读序列: 样本 %d..%d（%d 拍）' % (rseq[rs][0], rseq[re][0], LEN))
    print('同一轮逐点比较: %d 拍，错配 %d 个，最大偏差 %d' % (LEN, mismatch, maxdiff))
    print('写范围: 0x%04X..0x%04X，读范围: 0x%04X..0x%04X'
          % (min(wdata), max(wdata), min(rdata), max(rdata)))

    ok = calib and done and (not err) and aresetn and mismatch == 0 and maxdiff == 0
    print('\n================ 结论 ================')
    if ok:
        print('>>> 同一轮 512 拍递增数写入/读回逐点一致，测试通过')
    else:
        print('>>> 未通过，需检查错误标志或数据序列')
    return 0


if __name__ == '__main__':
    sys.exit(main())
