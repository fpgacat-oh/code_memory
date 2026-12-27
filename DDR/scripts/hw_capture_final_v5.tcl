# 上板 ILA 抓取最终脚本 v5 (Vivado 2020.2)
#   关键：run_hw_ila -> wait_on_hw_ila -> upload_hw_ila_data -> write_hw_ila_data -csv_file
set ROOT    [file normalize [file dirname [info script]]/..]
set bitfile [file normalize $ROOT/xpr/ddr.runs/impl_1/ddr3_top.bit]
set ltxfile [file normalize $ROOT/xpr/ddr.runs/impl_1/ddr3_top.ltx]
set csv     [file normalize $ROOT/sim/ila_capture.csv]

open_hw_manager
connect_hw_server -quiet
set tgt [lindex [get_hw_targets] 0]
open_hw_target $tgt
set hwdev [lindex [get_hw_devices] 0]
puts "HWDEV: $hwdev  PART=[get_property PART $hwdev]"

set_property PROGRAM.FILE $bitfile $hwdev
set_property PROBES.FILE  $ltxfile $hwdev
puts "===== PROGRAM ====="
program_hw_devices $hwdev
after 500
refresh_hw_device $hwdev
after 1000

set ilas [get_hw_ilas]
puts "ILA COUNT: [llength $ilas] : $ilas"
if {[llength $ilas] == 0} {
    puts "ERROR: NO ILA"
    close_hw_target $tgt
    close_hw_manager
    return
}
set ila [lindex $ilas 0]
puts "USING ILA: $ila"

catch {set_property CONTROL.CAPTURE_MODE ALWAYS $ila}
catch {set_property CONTROL.TRIGGER_MODE BASIC_ONLY $ila}
catch {set_property CONTROL.DATA_DEPTH 2048 $ila}
catch {set_property CONTROL.TRIGGER_POSITION 0 $ila}

puts "===== RUN + WAIT ====="
run_hw_ila $ila
wait_on_hw_ila $ila
refresh_hw_device $hwdev
puts "STATUS: [get_property STATUS.CORE_STATUS $ila]  SAMPLES=[get_property STATUS.SAMPLE_COUNT $ila]"

puts "===== UPLOAD ====="
set d [lindex [get_hw_ila_data] 0]
upload_hw_ila_data $ila
puts "TIMESTAMP after upload: [get_property TIMESTAMP $d]"

puts "===== EXPORT CSV ====="
catch {file delete -force $csv}
write_hw_ila_data -csv_file $csv $d
puts "CSV: $csv"
set fp [open $csv r]
set content [read $fp]
close $fp
puts "CSV LINES: [llength [split $content \n]]"
puts "CSV HEAD:"
puts [join [lrange [split $content \n] 0 4] \n]

close_hw_target $tgt
close_hw_manager
puts "===== DONE ====="
