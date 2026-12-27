################################################################################
# hw_capture.tcl - 上板验证：下载 bit、VIO 切数据源、ILA 抓取、导出 CSV
#
# 用法（两个工程通用，脚本自动识别顶层名）：
#   vivado -mode batch -source hw_capture.tcl -tclargs <native|axi> [src_sel] [len]
#
# 参数：
#   arg0 : native 或 axi
#   arg1 : 数据源 0=递增 1=PRBS（默认 0）
#   arg2 : 长度（默认 1024）
################################################################################
set ROOT [file normalize [file dirname [info script]]/..]

set BRANCH  [expr {[llength $argv] > 0 ? [lindex $argv 0] : "native"}]
set SRC_SEL [expr {[llength $argv] > 1 ? [lindex $argv 1] : 0}]
set LEN     [expr {[llength $argv] > 2 ? [lindex $argv 2] : 1024}]

if {$BRANCH eq "native"} {
    set TOPNAME ddr_native_top
} else {
    set TOPNAME ddr_axi_top
}

# 工程目录名可能是 ddr_top_<branch> 或 ddr_top_<branch>_v2，用通配符自动定位
set bit_cands [glob -nocomplain $ROOT/xpr/*.runs/impl_1/$TOPNAME.bit]
if {[llength $bit_cands] == 0} {
    puts "ERROR: no bitstream found under $ROOT/xpr/*.runs/impl_1/"
    exit 1
}
# 多个时取最新的
set BIT ""
set newest 0
foreach b $bit_cands {
    set t [file mtime $b]
    if {$t > $newest} { set newest $t; set BIT $b }
}
set LTX [file rootname $BIT].ltx
set CSV [file normalize $ROOT/sim/ila_capture_$BRANCH.csv]

puts "==================================================="
puts " BRANCH  : $BRANCH"
puts " TOP     : $TOPNAME"
puts " BIT     : $BIT"
puts " SRC_SEL : $SRC_SEL  (0=INC 1=PRBS)"
puts " LEN     : $LEN"
puts " CSV     : $CSV"
puts "==================================================="

foreach f [list $BIT $LTX] {
    if {![file exists $f]} { puts "ERROR: missing $f"; exit 1 }
}

open_hw_manager
connect_hw_server -allow_non_jtag
open_hw_target

set dev [lindex [get_hw_devices] 0]
puts "==== DEVICE: $dev ===="
current_hw_device $dev
refresh_hw_device -update_hw_probes false $dev

set_property PROGRAM.FILE $BIT $dev
set_property PROBES.FILE  $LTX $dev
program_hw_devices $dev
refresh_hw_device $dev

#------------------------------------------------------------
# VIO：设置控制量
#------------------------------------------------------------
set vios [get_hw_vios]
if {[llength $vios] == 0} { puts "ERROR: no VIO found"; exit 1 }
set vio [lindex $vios 0]
puts "==== VIO: $vio ===="
puts "---- probes ----"
foreach p [get_hw_probes -of_objects $vio] { puts "    [get_property NAME $p]" }

# VIO 探针名直接取自 HDL 端口名（vio_en / vio_src_sel / vio_len_cfg），
# 不带 probe_outN 前缀，故按名字精确匹配。
set en_probe  [lindex [get_hw_probes -of_objects $vio -filter {NAME =~ "*vio_en*"}] 0]
set src_probe [lindex [get_hw_probes -of_objects $vio -filter {NAME =~ "*vio_src_sel*"}] 0]
set len_probe [lindex [get_hw_probes -of_objects $vio -filter {NAME =~ "*vio_len_cfg*"}] 0]

if {$en_probe eq "" || $src_probe eq "" || $len_probe eq ""} {
    puts "ERROR: VIO probes not matched (en=$en_probe src=$src_probe len=$len_probe)"
    exit 1
}
puts "---- matched: en=$en_probe src=$src_probe len=$len_probe ----"

puts "---- set VIO: en=0, src=$SRC_SEL, len=$LEN ----"
# 先显式指定 radix 为 UNSIGNED，否则 1024 可能被当作十六进制写入
set_property OUTPUT_VALUE_RADIX UNSIGNED $len_probe
set_property OUTPUT_VALUE_RADIX UNSIGNED $src_probe
set_property OUTPUT_VALUE_RADIX UNSIGNED $en_probe

set_property OUTPUT_VALUE 0        $en_probe
set_property OUTPUT_VALUE $SRC_SEL $src_probe
set_property OUTPUT_VALUE $LEN     $len_probe
commit_hw_vio [list $en_probe $src_probe $len_probe]
after 500

# 读回确认
puts "---- VIO writeback check ----"
foreach p [list $en_probe $src_probe $len_probe] {
    puts "    [get_property NAME $p] = [get_property OUTPUT_VALUE $p]"
}

#------------------------------------------------------------
# 两个独立 ILA：ila_wr 抓写通道，ila_rd 抓读通道
#   触发分别用 wr_trig / rd_trig（进入写/读阶段的上升沿）
#------------------------------------------------------------
set ilas [get_hw_ilas]
if {[llength $ilas] < 2} {
    puts "ERROR: expected 2 ILAs (ila_wr / ila_rd), found [llength $ilas]"
    foreach i $ilas { puts "  $i" }
    exit 1
}

set hw_ila_wr ""
set hw_ila_rd ""
foreach i $ilas {
    set nm [get_property NAME $i]
    puts "==== found ILA: $nm ===="
    set pnames {}
    foreach p [get_hw_probes -of_objects $i] {
        lappend pnames [get_property NAME $p]
        puts "    [get_property NAME $p] width=[get_property WIDTH $p]"
    }
    # Vivado 不保留 HDL 实例名，只能靠探针特征区分：
    #   写 ILA 有 wr_trig / wr_done / wr_cnt
    #   读 ILA 有 rd_trig / rd_done / exp_data / err_cnt
    set has_wr 0
    set has_rd 0
    foreach pn $pnames {
        if {[string match "*wr_trig*" $pn] || [string match "*wr_done*" $pn]} { set has_wr 1 }
        if {[string match "*rd_trig*" $pn] || [string match "*exp_data*" $pn]} { set has_rd 1 }
    }
    if {$has_wr && !$has_rd} {
        set hw_ila_wr $i
        puts "    -> 判定为 【写通道 ILA】"
    } elseif {$has_rd} {
        set hw_ila_rd $i
        puts "    -> 判定为 【读通道 ILA】"
    }
}

if {$hw_ila_wr eq "" || $hw_ila_rd eq ""} {
    puts "ERROR: cannot distinguish ila_wr / ila_rd"
    exit 1
}
puts "==== ila_wr = $hw_ila_wr ===="
puts "==== ila_rd = $hw_ila_rd ===="

# ---- 写 ILA 触发 ----
set trig_wr [lindex [get_hw_probes -of_objects $hw_ila_wr -filter {NAME =~ "*wr_trig*"}] 0]
if {$trig_wr eq ""} {
    puts "ERROR: wr_trig probe not found"
    foreach p [get_hw_probes -of_objects $hw_ila_wr] { puts "    [get_property NAME $p]" }
    exit 1
}
puts "---- ila_wr trigger: [get_property NAME $trig_wr] = 1 ----"
set_property TRIGGER_COMPARE_VALUE eq1'b1 $trig_wr
catch {set_property CONTROL.TRIGGER_POSITION 0 $hw_ila_wr}

# ---- 读 ILA 触发 ----
set trig_rd [lindex [get_hw_probes -of_objects $hw_ila_rd -filter {NAME =~ "*rd_trig*"}] 0]
if {$trig_rd eq ""} {
    puts "ERROR: rd_trig probe not found"
    foreach p [get_hw_probes -of_objects $hw_ila_rd] { puts "    [get_property NAME $p]" }
    exit 1
}
puts "---- ila_rd trigger: [get_property NAME $trig_rd] = 1 ----"
set_property TRIGGER_COMPARE_VALUE eq1'b1 $trig_rd
catch {set_property CONTROL.TRIGGER_POSITION 0 $hw_ila_rd}

# 两个 ILA 同时布防（写先触发，读随后触发，各自独立记录）
run_hw_ila [list $hw_ila_wr $hw_ila_rd]

#------------------------------------------------------------
# 发 en 脉冲：0 -> 1 -> 0
#------------------------------------------------------------
puts "---- pulse en ----"
set_property OUTPUT_VALUE 1 $en_probe
commit_hw_vio [list $en_probe]
after 200
set_property OUTPUT_VALUE 0 $en_probe
commit_hw_vio [list $en_probe]

# 等两个 ILA 都触发
puts "---- waiting for triggers ----"
foreach i [list $hw_ila_wr $hw_ila_rd] {
    if {[catch {wait_on_hw_ila $i -timeout 30} err]} {
        puts "WARNING: wait_on_hw_ila $i: $err"
    } else {
        puts "    [get_property NAME $i] triggered"
    }
}
after 1000

#------------------------------------------------------------
# 导出两份 CSV（写通道 / 读通道 分开存）
#------------------------------------------------------------
file mkdir [file dirname $CSV]
set csv_wr [string map {.csv _wr.csv} $CSV]
set csv_rd [string map {.csv _rd.csv} $CSV]

upload_hw_ila_data $hw_ila_wr
set dwr [get_hw_ila_data -of_objects $hw_ila_wr]
if {$dwr eq ""} { set dwr [lindex [get_hw_ila_data] 0] }
write_hw_ila_data -force -csv_file $csv_wr $dwr
puts "==== CSV_WR WRITTEN: $csv_wr ===="

# 注意：Vivado 2020.2 没有 delete_hw_ila_data 命令，
# 两个 ILA 的数据靠 -of_objects 区分即可。

upload_hw_ila_data $hw_ila_rd
set drd [get_hw_ila_data -of_objects $hw_ila_rd]
if {$drd eq ""} {
    # 退回：取未被写通道占用的那个
    foreach d [get_hw_ila_data] {
        if {$d ne $dwr} { set drd $d; break }
    }
}
write_hw_ila_data -force -csv_file $csv_rd $drd
puts "==== CSV_RD WRITTEN: $csv_rd ===="

# 同时读回 VIO 观测值
puts "---- VIO probe_in (err/wr/rd) ----"
foreach p [get_hw_probes -of_objects $vio -filter {NAME =~ "*err_cnt*" || NAME =~ "*wr_cnt*" || NAME =~ "*rd_cnt*"}] {
    if {[string match "*_1*" $p]} { continue }
    puts "    [get_property NAME $p] = [get_property INPUT_VALUE $p]"
}

close_hw_target
close_hw_manager
puts "==== HW CAPTURE DONE ===="
