################################################################################
# run_sim_datgen.tcl - 用 xsim 跑 dat_gen 自检
################################################################################
set ROOT [file normalize [file dirname [info script]]/..]
set WORK "[file normalize $ROOT/sim_work]"

file delete -force $WORK
file mkdir $WORK
cd $WORK

puts "==== xvlog ===="
exec xvlog "$ROOT/dat_gen.sv" "$ROOT/tb_dat_gen.sv" 2>@1

puts "==== xelab ===="
exec xelab -debug typical tb_dat_gen -s sim_datgen 2>@1

puts "==== xsim ===="
exec xsim sim_datgen -runall 2>@1
