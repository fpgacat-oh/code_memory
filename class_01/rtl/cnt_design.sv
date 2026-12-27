`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company:
// Engineer:
//
// Create Date: 2026/11/05 20:05:24
// Design Name:
// Module Name: cnt_design
// Project Name:
// Target Devices:
// Tool Versions:
// Description:
//
// Dependencies:
//
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
//
//////////////////////////////////////////////////////////////////////////////////

module cnt_design(

    input  logic                        clk_100M                   ,
    input  logic                        reset                      ,//H
    output logic         [   7:0]       data                       ,
    input  logic                        en                         ,
    output logic                        data_vld                    
    );

/*设计一个递增测试数据信号，输出数据保持一下特征：
1.数据位宽可定义，
2.一帧数据长度可控，
3.每帧数据间隔可控，
4.输出dout dout_vld
5.最后一个数据做last标记
*/
    localparam                          DATA_WIDTH                  = 8                    ;
    localparam                          DATA_LENGTH                 = 16                   ;
    localparam                          DATA_CYCLE                  = 10                   ;

//GEN CNT
    logic                [  31:0]       cnt0                     ;
    always @(posedge clk_100M )
        begin
            if(reset)
                 cnt0<=0;
            else
                cnt0<=cnt0+1'b1;
        end

//
    logic                [   7:0]       cnt_1                    ;
    
    logic                               flag                     ;
    always @(posedge clk_100M )
        begin
            if(reset)
                flag<=0;
            else if(en)
                flag<=1;
            else
                flag<=0;
        end
    logic                [   7:0]       cnt_reg                  ;
    always@(posedge clk_100M)begin
        if(reset)begin
            cnt_reg<=0;
        end
        else if(cnt_reg==DATA_LENGTH+DATA_CYCLE-1)begin
            cnt_reg<=0;
        end
        else if(flag)begin
            cnt_reg<=cnt_reg+1'b1;
        end
    end
    logic                               temp_en                  ;
        always @(posedge clk_100M )
            begin
            temp_en<=en;
            end
    logic                               en_r                     ;
    assign                              en_r                        = ~temp_en &&  en      ;

    always @(posedge clk_100M)
        begin
            if(reset)
               data_vld<=0;
            // else if(en_r)begin
            //     data_vld<=0;
            // end
            else if(cnt_reg<16 && flag)
                data_vld<=1;
            else
                data_vld<=0;
        end
    // always @(posedge clk_100M )
    //     begin
    //         if(reset)
    //             data_vld<=0;  
    //         else if(cnt_1>=DATA_LENGTH)begin
    //             data_vld<=0;
    //         end                                  
    //         else if(en)
    //             data_vld<=1;                                        
    //     end
    
    // always @(posedge clk_100M )          
    //     begin                                        
    //         if(reset)                               
    //             cnt_1<=0; 
    //         else if(cnt_1==DATA_LENGTH+DATA_CYCLE)begin
    //             cnt_1<=0; 
    //         end                                  
    //         else if(data_vld)                                
    //             cnt_1<=cnt_1+1'b1;  
    //         else  
    //             cnt_1<=0;                                                                     
    //     end  

//（8）生成以一个周期可控的PWM波形
endmodule
