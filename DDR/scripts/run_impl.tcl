################################################################################
# 综合 -> 实现 -> 生成 bitstream
################################################################################
set ROOT [file normalize [file dirname [info script]]/..]
open_project $ROOT/xpr/ddr.xpr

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

# 检查错误（Vivado 2020.2 无 get_msgs，用 catch 兼容）
set errs {}
catch {set errs [get_msgs -severity ERROR]}
puts "ERROR COUNT: [llength $errs]"

# bit文件
set bit [get_files -filter {FILE_TYPE == Bitstream}]
puts "BIT FILES: $bit"

# Vivado 2020.2 无 save_project 命令；run 结束后工程状态已由 Vivado 自动保存
catch {save_project} save_msg
close_project
puts "===== IMPL DONE ====="
