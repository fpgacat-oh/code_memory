onbreak {quit -f}
onerror {quit -f}

vsim -lib xil_defaultlib ila_mig_opt

do {wave.do}

view wave
view structure
view signals

do {ila_mig.udo}

run -all

quit -force
