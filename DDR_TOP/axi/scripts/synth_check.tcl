################################################################################
# synth_check.tcl - 综合并检查语法/资源，供两个工程复用
################################################################################
set ROOT [file normalize [file dirname [info script]]/..]

open_project [lindex [glob $ROOT/xpr/*.xpr] 0]

puts "==== SYNTH ===="
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1

set st [get_property STATUS [get_runs synth_1]]
puts "==== SYNTH STATUS: $st ===="

if {[string match "*ERROR*" $st]} {
    puts "==== SYNTH FAILED ===="
} else {
    open_run synth_1 -name synth_1
    report_utilization -file $ROOT/xpr/util_synth.rpt
    puts "==== SYNTH OK ===="
    close_design
}

close_project
puts "==== DONE ===="
