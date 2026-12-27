################################################################################
# 综合 -> 实现 -> 生成 bitstream（DDR_AXI_INC 分支）
################################################################################
set ROOT [file normalize [file dirname [info script]]/..]
open_project $ROOT/xpr/ddr_axi_inc.xpr

puts "===== RESET RUNS ====="
reset_run synth_1
reset_run impl_1

puts "===== SYNTHESIS ====="
launch_runs synth_1 -jobs 4
wait_on_run synth_1
puts "SYNTH: [get_property STATUS [get_runs synth_1]]"

puts "===== IMPLEMENTATION ====="
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
puts "IMPL: [get_property STATUS [get_runs impl_1]]"

set errs {}
catch {set errs [get_msgs -severity ERROR]}
puts "ERROR COUNT: [llength $errs]"

set bit [get_files -filter {FILE_TYPE == Bitstream}]
puts "BIT FILES: $bit"

close_project
puts "===== IMPL DONE ====="
