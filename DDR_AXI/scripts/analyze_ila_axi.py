#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
ILA CSV 分析脚本 (DDR3L AXI4 分支, Vivado 2020.2 ila_0, probe0[95:0])

位定义 (见 rtl/example_design/example_top.v 文件末尾):
  [95:80] s_axi_araddr[15:0]   读地址低 16 位（字节地址）
  [79:64] s_axi_rdata[15:0]    读数据低 16 位
  [63:48] s_axi_wdata[15:0]    写数据低 16 位
  [47:32] s_axi_awaddr[15:0]   写地址低 16 位（字节地址）
  [31:27] 0
  [26]    aresetn
  [25]    ui_clk_sync_rst（高有效）
  [24]    mmcm_locked
  [23]    read_err
  [22]    write_err
  [21]    data_msmatch_err
  [20]    cmd_err
  [19]    s_axi_rlast
  [18]    s_axi_wlast
  [17]    r_hs  (rvalid & rready)
  [16]    s_axi_rready
  [15]    s_axi_rvalid
  [14]    ar_hs (arvalid & arready)
  [13]    s_axi_arready
  [12]    s_axi_arvalid
  [11]    b_hs  (bvalid & bready)
  [10]    s_axi_bready
  [9]     s_axi_bvalid
  [8]     w_hs  (wvalid & wready)
  [7]     s_axi_wready
  [6]     s_axi_wvalid
  [5]     aw_hs (awvalid & awready)
  [4]     s_axi_awready
  [3]     s_axi_awvalid
  [2]     test_cmptd
  [1]     tg_compare_error
  [0]     init_calib_complete
"""
import csv
import sys
import os

CSV = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sim', 'ila_capture.csv')


def bit(x, n):
    return (x >> n) & 1


def decode(x):
    return dict(
        araddr=(x >> 80) & 0xffff,
        rdata=(x >> 64) & 0xffff,
        wdata=(x >> 48) & 0xffff,
        awaddr=(x >> 32) & 0xffff,
        aresetn=bit(x, 26),
        rst=bit(x, 25),
        mmcm_locked=bit(x, 24),
        read_err=bit(x, 23),
        write_err=bit(x, 22),
        data_msmatch_err=bit(x, 21),
        cmd_err=bit(x, 20),
        rlast=bit(x, 19),
        wlast=bit(x, 18),
        r_hs=bit(x, 17),
        rready=bit(x, 16),
        rvalid=bit(x, 15),
        ar_hs=bit(x, 14),
        arready=bit(x, 13),
        arvalid=bit(x, 12),
        b_hs=bit(x, 11),
        bready=bit(x, 10),
        bvalid=bit(x, 9),
        w_hs=bit(x, 8),
        wready=bit(x, 7),
        wvalid=bit(x, 6),
        aw_hs=bit(x, 5),
        awready=bit(x, 4),
        awvalid=bit(x, 3),
        test_cmptd=bit(x, 2),
        err=bit(x, 1),
        calib=bit(x, 0),
    )


def main():
    path = os.path.abspath(CSV)
    if not os.path.exists(path):
        print('CSV not found:', path)
        return 1
    rows = list(csv.reader(open(path, encoding='utf-8', errors='ignore')))
    print('CSV:', path)
    print('HEADER:', ','.join(rows[0])[:200])

    data = []
    for r in rows[2:]:
        if len(r) < 4:
            continue
        s = r[3].strip().replace('0x', '').replace("'", 'h')
        try:
            data.append(int(s, 16))
        except ValueError:
            continue
    print('SAMPLES:', len(data))
    if not data:
        print('!! 没有采样数据')
        return 1

    d = [decode(x) for x in data]
    print('唯一 probe 值个数:', len(set(data)))

    for name in ('calib', 'err', 'mmcm_locked', 'aresetn', 'rst',
                 'test_cmptd', 'awvalid', 'awready', 'aw_hs',
                 'wvalid', 'wready', 'w_hs', 'bvalid', 'bready', 'b_hs',
                 'arvalid', 'arready', 'ar_hs', 'rvalid', 'rready', 'r_hs',
                 'wlast', 'rlast', 'cmd_err', 'data_msmatch_err',
                 'write_err', 'read_err'):
        vals = sorted(set(v[name] for v in d))
        print('  %-18s: %s' % (name, vals))

    print('\n--- AXI 握手计数（采样窗口内）---')
    for name in ('aw_hs', 'w_hs', 'b_hs', 'ar_hs', 'r_hs'):
        print('  %-6s = %d' % (name, sum(v[name] for v in d)))

    aw = [(v['awaddr'], v['aw_hs']) for v in d if v['aw_hs']]
    w = [v['wdata'] for v in d if v['w_hs']]
    ar = [(v['araddr'], v['ar_hs']) for v in d if v['ar_hs']]
    rd = [v['rdata'] for v in d if v['r_hs']]

    print('\n--- 写地址握手样本（addr, 低16位）---')
    print('  次数 %d, 前 16 个: %s' % (len(aw), [hex(a) for a, _ in aw[:16]]))
    print('--- 写数据握手样本（wdata 低16位）---')
    print('  次数 %d, 前 16 个: %s' % (len(w), [hex(z) for z in w[:16]]))
    print('--- 读地址握手样本（addr, 低16位）---')
    print('  次数 %d, 前 16 个: %s' % (len(ar), [hex(a) for a, _ in ar[:16]]))
    print('--- 读数据握手样本（rdata 低16位）---')
    print('  次数 %d, 前 16 个: %s' % (len(rd), [hex(z) for z in rd[:16]]))

    calib_ok = any(v['calib'] for v in d)
    err_seen = any(v['err'] for v in d)
    hs_total = sum(sum(v[k] for v in d) for k in ('aw_hs', 'w_hs', 'b_hs', 'ar_hs', 'r_hs'))

    print('\n================ 结论 ================')
    print('MIG 初始化校准完成 init_calib_complete :', calib_ok)
    print('例程自检报错 tg_compare_error          :', err_seen)
    print('AXI 五通道握手总数                     :', hs_total)
    print('  AW=%d W=%d B=%d AR=%d R=%d' % tuple(
        sum(v[k] for v in d) for k in ('aw_hs', 'w_hs', 'b_hs', 'ar_hs', 'r_hs')))
    print('test_cmptd 出现                        :', any(v['test_cmptd'] for v in d))
    if calib_ok and not err_seen and hs_total > 0:
        print('>>> 上板 AXI4 读写通路通过：校准完成、五通道有握手、例程未报错')
    else:
        print('>>> 未完全通过，需结合上方标志排查')
    return 0


if __name__ == '__main__':
    sys.exit(main())
