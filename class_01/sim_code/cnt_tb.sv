`timescale 1ns / 1ns
module    cnt_tb();
    reg                                 clk                      ;
    reg                                 reset                    ;
    reg                                 en_0                      = 0;
    reg                                 en_1                      = 0;
    reg                                 en_2                      = 0;
    reg                                 en_3                      = 0;
    reg                                 en_4                      = 0;
    reg                                 en_5                      = 0;
     reg                                en_6                      = 0;
    wire                                flag_1                   ;

    initial
        begin
            #2
                    reset = 0   ;
                    clk = 0     ;
            #10
                    reset = 1   ;
        end
                                                           
    parameter                           CLK_FREQ                    = 100                  ;//Mhz                       
    always # ( 1000/CLK_FREQ/2 ) clk = ~clk ;

    initial begin
        #1000
        en_0=1;
    end
    initial begin
        #2000
        en_1=1;
        #3000;
        en_1=0;
    end
    initial begin
        #2000
        en_2=1;
        #3000;
        en_2=0;
    end
    initial begin
        #1000
        en_3=1;
    end
    initial begin
        #1000
        en_4=1;
    end
    initial begin
        #1000
        en_5=1;
    end
    initial begin
        #1000
        en_6=1;
    end                                                           
cnt_fina U1(
    .clk                                (clk                       ),// (input)
    .reset                              (reset                     ),// (input)
    .en_0                               (en_0                      ),// (input)
    .en_1                               (en_1                      ),// (input)
    .en_2                               (en_2                      ),// (input)
    .en_3                               (en_3                      ),// (input)
    .en_4                               (en_4                      ),// (input)
    .en_5                               (en_5                      ),// (input)
    .en_6                               (en_6                      ),// (input)
    .flag_1                             (flag_1                    ) // (output)
);




                                                 
endmodule