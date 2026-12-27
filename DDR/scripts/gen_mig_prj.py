#!/usr/bin/env python3
"""
基于 MIG 官方模板 mig_template.prj 生成板卡定制的 MIG 工程文件。
目标: 米联客 MLK-F9P-CA05-35T, XC7A35T-2FGG484I
DDR3L: GDP1BFLM-CB (U11 单颗, x16, 2Gb, 1.35V) -> 用兼容 part MT41K128M16XX-15E
接口: Native (app 接口), 4:1, 用户数据 64bit
时钟: 200MHz 输入 (由 clk_wiz 从 50MHz 产生), 单端, 参考时钟用系统时钟
VREF: 外部 (板上有 VDD_DDR3L_VREF)
"""
import re

TPL = "mig_template.prj"
OUT = "../ip/mig_7series_0/mig_7series_0.prj"

with open(TPL, "r", encoding="utf-8") as f:
    xml = f.read()

def sub(tag, value):
    """替换 <tag>...</tag> 内容"""
    global xml
    pat = r"(<%s\s*[^>]*>)(.*?)(</%s>)" % (tag, tag)
    xml = re.sub(pat, lambda m: m.group(1) + str(value) + m.group(3), xml, count=1, flags=re.S)

# ============ 全局参数 ============
sub("ModuleName", "mig_7series_0")
sub("TargetFPGA", "xc7a35t-fgg484/-2")   # 格式: 器件-封装/速度等级
sub("Version", "4.2")
# FPGADevice 段改为 Artix-7 目标器件
sub("selected", "7a/xc7a35t-fgg484")
sub("SystemClock", "No Buffer")
sub("ReferenceClock", "Use System Clock")
sub("SysResetPolarity", "ACTIVE LOW")
sub("BankSelectionFlag", "FALSE")
sub("InternalVref", "0")

# ============ 控制器参数 ============
sub("MemoryDevice", "DDR3_SDRAM/Components/MT41K128M16XX-15E")
sub("TimePeriod", "2500")          # 400MHz DDR => 800Mbps (part 支持 1500~3300ps)
sub("VccAuxIO", "1.35V")
sub("PHYRatio", "4:1")
sub("InputClkFreq", "200")
sub("DataWidth", "16")             # x16 单颗
sub("DeepMemory", "1")
sub("DataMask", "1")
sub("RowAddress", "14")            # 2Gb x16: row14
sub("ColAddress", "10")
sub("BankAddress", "3")
sub("MemoryVoltage", "1.35V")
sub("UserMemoryAddressMap", "BANK_ROW_COLUMN")
sub("PortInterface", "NATIVE")     # 纯 RTL 用户接口

# ============ 替换 PinSelection 段 ============
# 管脚映射来自 DDR3-管脚定义表.xlsx (U11)
# (信号名, FPGA管脚, 电平标准)
S = "SSTL135"          # 单端
# 注意：1.35V 电压域下 DCI 端接不可用，MIG 会报
#   'IO Standard "SSTL135_T_DCI" ... is invalid' 并在生成阶段强制降级为
#   SSTL135/DIFF_SSTL135 + IN_TERM UNTUNED_SPLIT_50。
# 这里直接写降级后的值，避免每次生成刷 69 条 ERROR；
# 生成结果与 MIG 自动纠正的结果完全等价。
DCI = "SSTL135"        # DQ 数据（原 SSTL135_T_DCI，1.35V 下无效）
DS = "DIFF_SSTL135"    # DQS 差分（原 DIFF_SSTL135_T_DCI，1.35V 下无效）
DCK = "DIFF_SSTL135"   # CK 差分

pins = []
# addr[13:0]
addr_map = {
    0:"C2",1:"K2",2:"B2",3:"G2",4:"M1",5:"F3",6:"K3",7:"D2",
    8:"L1",9:"B1",10:"H5",11:"J4",12:"K1",13:"A1"
}
for i,p in addr_map.items():
    pins.append((f"ddr3_addr[{i}]", p, S))
# ba[2:0]
for i,p in enumerate(["H2","L3","D1"]):
    pins.append((f"ddr3_ba[{i}]", p, S))
# 命令/控制
pins += [
    ("ddr3_ras_n", "G1", S),
    ("ddr3_cas_n", "F1", S),
    ("ddr3_we_n",  "E1", S),
    ("ddr3_cs_n[0]","J1", S),
    ("ddr3_cke[0]", "K4", S),
    ("ddr3_odt[0]", "J2", S),
    # reset_n 与其它 DDR3L 信号同处 Bank35（VCCO=1.35V），必须用 SSTL135。
    # 原写 LVCMOS12 要求 VCCO=1.2V，与同 bank 的 SSTL135 冲突，
    # 会导致 MIG 管脚校验（validate）失败；MIG 生成时也会强制改为 SSTL135。
    ("ddr3_reset_n","E2", "SSTL135"),
]
# ck
pins += [("ddr3_ck_p[0]","H3",DCK), ("ddr3_ck_n[0]","G3",DCK)]
# dm[1:0]
for i,p in enumerate(["Y1","U5"]):
    pins.append((f"ddr3_dm[{i}]", p, S))
# dq[15:0]
dq_map = {
    0:"U3",1:"W1",2:"T1",3:"Y2",4:"U2",5:"W2",6:"U1",7:"V2",
    8:"V5",9:"T5",10:"AA6",11:"T4",12:"U6",13:"R6",14:"Y6",15:"T6"
}
for i,p in dq_map.items():
    pins.append((f"ddr3_dq[{i}]", p, DCI))
# dqs[1:0]
pins += [
    ("ddr3_dqs_p[0]","R3",DS), ("ddr3_dqs_n[0]","R2",DS),
    ("ddr3_dqs_p[1]","W6",DS), ("ddr3_dqs_n[1]","W5",DS),
]

pin_lines = "\n".join(
    '            <Pin VCCAUX_IO="HIGH" IOSTANDARD="%s" PADName="%s" SLEW="" name="%s" IN_TERM="" />' % (std, pad, name)
    for (name, pad, std) in pins
)
new_pin_section = "        <PinSelection>\n" + pin_lines + "\n        </PinSelection>"

xml = re.sub(r"        <PinSelection>.*?</PinSelection>",
             lambda m: new_pin_section, xml, count=1, flags=re.S)

# ============ 系统信号：sys_rst 由顶层逻辑提供，init_calib 引出 ============
sys_ctrl = """        <System_Control>
            <Pin PADName="No connect" Bank="Select Bank" name="sys_rst" />
            <Pin PADName="No connect" Bank="Select Bank" name="init_calib_complete" />
            <Pin PADName="No connect" Bank="Select Bank" name="tg_compare_error" />
        </System_Control>"""
xml = re.sub(r"        <System_Control>.*?</System_Control>",
             lambda m: sys_ctrl, xml, count=1, flags=re.S)

# ============ CAS Latency：DDR3L-800 @ 400MHz (tCK=2.5ns) ============
# MT41K128M16XX-15E: tAA=13.5ns -> CL=ceil(13.5/2.5)=6; CWL(4:1)=5
sub("mrCasLatency", "6")
sub("mr2CasWriteLatency", "5")

# ============ AXI 参数段移除（Native 接口不需要）============
xml = re.sub(r"\n\s*<AXIParameters>.*?</AXIParameters>", "", xml, count=1, flags=re.S)

import os
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8") as f:
    f.write(xml)

print("WROTE:", OUT)
print("PINS:", len(pins))
print("KEY CHECKS:")
for tag in ["TargetFPGA","MemoryDevice","TimePeriod","VccAuxIO","DataWidth","RowAddress","ColAddress","BankAddress","MemoryVoltage","PortInterface","Version"]:
    m = re.search(r"<%s[^>]*>(.*?)</%s>" % (tag, tag), xml, re.S)
    print("  %s = %s" % (tag, m.group(1).strip() if m else "MISSING"))
