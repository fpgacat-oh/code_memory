################################################################################
# run_impl.tcl - 综合 + 实现 + 生成 bitstream（两个工程通用）
################################################################################
set ROOT [file normalize [file dirname [info script]]/..]

set xprs [glob -nocomplain $ROOT/xpr/*.xpr]
if {[llength $xprs] == 0} {
    puts "ERROR: no xpr found under $ROOT/xpr"
    exit 1
}
open_project [lindex $xprs 0]
puts "==== PROJECT: [current_project] ===="

# 综合
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
set st [get_property STATUS [get_runs synth_1]]
puts "==== SYNTH: $st ===="
if {[string match "*ERROR*" $st]} { exit 1 }

# 实现（含 place/route/bitstream）
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
set st2 [get_property STATUS [get_runs impl_1]]
puts "==== IMPL: $st2 ===="

if {[string match "*ERROR*" $st2]} {
    puts "==== IMPL FAILED ===="
    exit 1
}

# 报告
open_run impl_1
report_utilization    -file $ROOT/xpr/util_impl.rpt
report_timing_summary -file $ROOT/xpr/timing_impl.rpt
report_drc            -file $ROOT/xpr/drc_impl.rpt
report_cdc            -file $ROOT/xpr/cdc_impl.rpt
close_design

close_project
puts "==== IMPL DONE ===="
