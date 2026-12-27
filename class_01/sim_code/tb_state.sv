`timescale 1ns/1ns
module    state_design_tb();
    logic                               clk_100M                 ;
    logic                               reset                    ;
    logic                [   7:0]       vio                       = 0;
    logic                               data                     ;


    initial
        begin
            #2
                    reset = 0   ;
                    clk_100M = 0     ;
            #10
                    reset = 1   ;
    end
                                                           
                        
    always # 5 clk_100M = ~clk_100M ;
    
    initial begin
        #30000
        vio=1;
        #600000
        vio=0;
        #600000
        vio=1;
        #600000
        vio=0;
        #600000
        vio=1;
        #600000
        vio=0;
    end
    logic                               led1                     ;
state_design u_state_design(
    .clk_100M                           (clk_100M                  ),// (input)
    .reset                              (reset                     ),// (input)// low
    .key                                (vio                       ),// (input)
    .led1                               (led1                      ),
    .data                               (data                      ) // (output)
);




endmodule