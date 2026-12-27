#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
ILA CSV 分析脚本 (DDR3L 递增数读写测试, Vivado 2020.2 ila_0)

probe0[127:0] 位定义 (见 rtl/ddr3_top.v):
  [127:112] hb_cnt              ui_clk 心跳计数 (每拍 +1)
  [111:96]  err_cnt              校验错误计数
  [95:80]   rd_cnt               已校验读数据数
  [79:48]   app_wdf_data[31:0]   写入数据低 32 位 (递增数)
  [47:16]   app_rd_data[31:0]    读回数据低 32 位
  [15]      app_rd_data_valid
  [14]      app_wdf_rdy
  [13]      app_wdf_wren
  [12]      app_rdy
  [11]      app_en
  [10]      wr_done
  [9]       rd_done
  [8]       wr_busy
  [7]       rd_busy
  [6]       init_calib_complete
  [5]       led_pass
  [4]       led_fail
  [3:1]     app_cmd              000=WRITE, 001=READ
  [0]       固定 0
"""
import csv
import sys
import os

CSV = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sim', 'ila_capture.csv')


def bit(x, n):
    return (x >> n) & 1


def decode(x):
    return dict(
        hb=x >> 112,
        err=(x >> 96) & 0xffff,
        rd=(x >> 80) & 0xffff,
        wd=(x >> 48) & 0xffffffff,
        rddata=(x >> 16) & 0xffffffff,
        rdvalid=bit(x, 15),
        wdf_rdy=bit(x, 14),
        wdf_wren=bit(x, 13),
        app_rdy=bit(x, 12),
        app_en=bit(x, 11),
        wr_done=bit(x, 10),
        rd_done=bit(x, 9),
        wr_busy=bit(x, 8),
        rd_busy=bit(x, 7),
        calib=bit(x, 6),
        led_pass=bit(x, 5),
        led_fail=bit(x, 4),
        cmd=(x >> 1) & 7,
    )


def main():
    path = os.path.abspath(CSV)
    if not os.path.exists(path):
        print('CSV not found:', path)
        return 1
    rows = list(csv.reader(open(path, encoding='utf-8', errors='ignore')))
    print('CSV:', path)
    print('HEADER:')
    for r in rows[:2]:
        print('  ', ','.join(r)[:200])

    data = []
    for r in rows[2:]:
        if len(r) < 4:
            continue
        s = r[3].strip().replace('0x', '').replace("'", 'h')
        try:
            data.append(int(s, 16))
        except ValueError:
            continue
    print('\nSAMPLES:', len(data))
    if not data:
        print('!! 没有采样数据')
        return 1

    d = [decode(x) for x in data]
    hb = [v['hb'] for v in d]
    print('ui_clk 心跳 hb_cnt: %d -> %d, 变化次数 %d  (非0 => ui_clk 正常)' %
          (min(hb), max(hb), sum(1 for i in range(1, len(hb)) if hb[i] != hb[i-1])))
    print('唯一 probe 值个数:', len(set(data)))

    for name in ('calib', 'led_pass', 'led_fail', 'wr_busy', 'rd_busy',
                 'wr_done', 'rd_done', 'app_en', 'app_rdy', 'wdf_wren',
                 'wdf_rdy', 'rdvalid'):
        print('  %-20s: %s' % (name, sorted(set(v[name] for v in d))))

    print('err_cnt 范围: %d ~ %d' % (min(v['err'] for v in d), max(v['err'] for v in d)))
    print('rd_cnt  范围: %d ~ %d' % (min(v['rd'] for v in d), max(v['rd'] for v in d)))
    print('app_cmd 取值:', sorted(set(v['cmd'] for v in d)))

    # 写握手: (app_en & app_rdy) 且 cmd==WRITE 且 wdf_wren & wdf_rdy
    wr = [v['wd'] for v in d if v['app_en'] and v['app_rdy'] and v['cmd'] == 0
          and v['wdf_wren'] and v['wdf_rdy']]
    # 读有效数据
    rd = [v['rddata'] for v in d if v['rdvalid']]

    print('\n--- 写入数据序列 (握手时 app_wdf_data[31:0]) ---')
    print('  个数 %d : %s' % (len(wr), [hex(z) for z in wr[:24]]))
    print('--- 读回数据序列 (app_rd_data_valid) ---')
    print('  个数 %d : %s' % (len(rd), [hex(z) for z in rd[:24]]))

    if wr:
        ok = all(wr[i] == (wr[0] + i) & 0xffffffff for i in range(len(wr)))
        print('写入序列是否严格递增: %s' % ok)
    if rd:
        ok = all(rd[i] == (rd[0] + i) & 0xffffffff for i in range(len(rd)))
        print('读回序列是否严格递增: %s' % ok)
    if wr and rd:
        n = min(len(wr), len(rd))
        match = sum(1 for i in range(n) if wr[i] == rd[i])
        print('写/读前 %d 笔逐笔比对: %d 匹配, %d 不匹配' % (n, match, n - match))

    # 按轮分组：以 wr_done 上升沿为界，检查单轮写/读序列是否等于 0..15
    print('\n--- 按轮分组 (wr_done 上升沿为界, 期望 0..15) ---')
    starts = [i for i in range(1, len(d)) if d[i]['wr_done'] and not d[i-1]['wr_done']]
    print('轮边界:', starts[:8])
    expect = list(range(16))
    for k in range(min(3, len(starts) - 1)):
        seg = d[starts[k]:starts[k+1]]
        w = [q['wd'] for q in seg if q['app_en'] and q['app_rdy'] and q['cmd'] == 0
             and q['wdf_wren'] and q['wdf_rdy']]
        r = [q['rddata'] for q in seg if q['rdvalid']]
        print('  轮%d: 写%d笔 %s' % (k, len(w), w))
        print('        读%d笔 %s' % (len(r), r))
        print('        写==0..15: %s | 读==0..15: %s | 写==读: %s' %
              (w == expect[:len(w)], r == expect[:len(r)], w == r))

    # 最终结论
    print('\n================ 结论 ================')
    calib_ok = any(v['calib'] for v in d)
    pass_seen = any(v['led_pass'] for v in d)
    fail_seen = any(v['led_fail'] for v in d)
    maxerr = max(v['err'] for v in d)
    print('MIG 初始化校准完成 :', calib_ok)
    print('ui_clk 运行         :', max(hb) > min(hb))
    print('led_pass 出现       :', pass_seen)
    print('led_fail 出现       :', fail_seen)
    print('err_cnt 最大值      :', maxerr)
    if calib_ok and pass_seen and not fail_seen and maxerr == 0:
        print('>>> 上板 DDR3L 递增数读写测试通过 (写 -> 读 -> 校验一致)')
    else:
        print('>>> 测试未完全通过，需继续排查 (见上方序列)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
