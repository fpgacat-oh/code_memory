#!/usr/bin/env python3
"""
从 Native 干净版 prj 生成 AXI 版 prj。
只做两处修改（已用 DDR_AXI 的官方生成物比对确认）：
  1. PortInterface : NATIVE -> AXI
  2. System_Control : 清空（AXI 模式下由 MIG 内部处理复位，无需引脚）
其余参数（DDR3L 颗粒/时序/管脚/电平）完全不变。
"""
import re, sys, os

SRC = r"D:\class\code_memory\DDR\ip\mig_7series_0\mig_7series_0.prj"
DST = r"D:\class\code_memory\DDR_TOP\axi\mig_7series_0.prj"

with open(SRC, "r", encoding="utf-8") as f:
    xml = f.read()

# 1. PortInterface -> AXI
xml, n1 = re.subn(r"<PortInterface>NATIVE</PortInterface>",
                  "<PortInterface>AXI</PortInterface>", xml)
if n1 != 1:
    sys.exit("ERROR: PortInterface 替换失败 n=%d" % n1)

# 2. 清空 System_Control
xml, n2 = re.subn(r"<System_Control>.*?</System_Control>",
                  "<System_Control>\n        </System_Control>", xml, flags=re.S)
if n2 != 1:
    sys.exit("ERROR: System_Control 替换失败 n=%d" % n2)

os.makedirs(os.path.dirname(DST), exist_ok=True)
with open(DST, "w", encoding="utf-8") as f:
    f.write(xml)

print("WROTE:", DST)
print("PortInterface :", "AXI" if "<PortInterface>AXI" in xml else "FAIL")
sc = re.search(r"<System_Control>(.*?)</System_Control>", xml, re.S).group(1)
print("System_Control:", "空(正确)" if sc.strip() == "" else "非空!" + sc.strip()[:60])
print("T_DCI 残留:", xml.count("_T_DCI"))
print("LVCMOS 残留:", xml.count("LVCMOS"))
print("DataWidth:", re.search(r"<DataWidth>(\d+)", xml).group(1))
print("Pin 条数:", len(re.findall(r"<Pin\b", xml)))
