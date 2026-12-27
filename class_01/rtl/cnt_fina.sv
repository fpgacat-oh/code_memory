
module cnt_fina(
    input  logic                        clk                        ,
    input  logic                        reset                      ,
    input  logic                        en_0                       ,
    input  logic                        en_1                       ,
    input  logic                        en_2                       ,
    input  logic                        en_3                       ,
    input  logic                        en_4                       ,
    input  logic                        en_5                       ,
    input  logic                        en_6                       ,
    output logic                        flag_1                      
    );
    localparam                          CNT_0_MAX                   = 400                  ;
    //case_0:设计一个计数器，当上电后，计数器自动累加。
    logic                [$clog2(CNT_0_MAX)-1:0]cnt_0                    ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                cnt_0<=0;
            else
                cnt_0<=cnt_0+1'B1;
        end
    //case_1:设计一个计数器，满足以下需求：当接收到en后，计数器开始增加，当计数到8us时，计数清零，重新计数
    localparam                          CNT_1_MUX                   = 800                  ;
    logic                [$clog2(CNT_1_MUX)-1:0]cnt_1                    ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                cnt_1<=0;
            else if(cnt_1==CNT_1_MUX-1)begin
                cnt_1<=0;
            end
            else if(en_0)
                cnt_1<=cnt_1+1'b1;
            else
                cnt_1<=0;
        end
    //case_2:设计一个计数器，满足以下需求：当接收到en后，计数器开始增加，当计数到8us时，计数清零，重新计数.当使能en不存在时，中断计数，并保持cnt的输出
    localparam                          CNT_2_MAX                   = 800                  ;
    logic                [$clog2(CNT_2_MAX)-1:0]cnt_2                    ;
    always @(posedge clk or negedge reset)
    begin
        if(!reset)
             cnt_2<=0;
        else if(en_1)
            cnt_2<=(cnt_2==CNT_2_MAX-1)?0:cnt_2+1'b1;
    end
    //case3:设计一个计数器，满足以下需求：当接收到en后，计数器开始增加，当计数到8us时，计数清零，重新计数.当使能en不存在时，中断计数，cnt输出0
    localparam                          CNT_3_MAX                   = 800                  ;
    logic                [$clog2(CNT_3_MAX)-1:0]cnt_3                    ;
    always @(posedge clk or negedge reset)
    begin
        if(!reset)
             cnt_3<=0;
        else if(en_2)
            cnt_3<=(cnt_3==CNT_3_MAX-1)?0:cnt_3+1'b1;
        else
           cnt_3<=0;
    end
    //case4:设计一个计数器，满足以下需求：当接收到en后，计数器开始增加，当计数到200时，dout输出AA，其他时刻，dout为0；
    logic                [  31:0]       cnt_4                    ;
    logic                [   7:0]       dout_0                   ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                    cnt_4<=0;
            else if(en_3)
                cnt_4<=cnt_4+1'b1;
        end
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                    dout_0<=0;
            else if(cnt_4==32'd199)
                    dout_0<=8'hAA;
            else
                dout_0<=0;
        end
    //case5:设计一个计数器，满足以下需求：当接收到en后，计数器开始增加，当计数范围在150~200时，dout输出AA，其他时刻，dout为0；
    logic                [  31:0]       cnt_5                    ;
    logic                [   7:0]       dout_1                   ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                    cnt_5<=0;
            else if(en_4)
                cnt_5<=cnt_5+1'b1;
        end
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                    dout_1<=0;
            else if(cnt_5>=150 && cnt_5<199)
                    dout_1<=8'hAA;
            else
                dout_1<=0;
        end
    /*case 6:设计一个递增测试数据信号，输出数据保持一下特征：1.数据位宽可定义，2.一帧数据长度可控，3.每帧数据间隔可控，4.输出dout dout_vld，5.最后一个数据做last标记,6.使能控制*/
    localparam                          WIDTH                       = 16                   ;
    localparam                          DATA_LANGTH                 = 128                  ;
    localparam                          FRAM_CYC                    = 32                   ;
    logic                [WIDTH-1:0]    cnt_6                    ;//数据标号
    logic                               data2_vld                ;
    logic                [WIDTH-1:0]    dout_2                   ;
    logic                [WIDTH-1:0]    data2_temp               ;
    localparam                          CNT_MAX_6                   = FRAM_CYC+DATA_LANGTH ;
    //生成的递增信号
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                dout_2<=0;
            else
                dout_2<=dout_2+1'b1;
        end
    //cnt_6基于使能计算，在en后的时钟上升沿，开始累加
    logic                    en_5_temp                ;
    always@(posedge clk)begin
         en_5_temp<=en_5   ;
         data2_temp<=dout_2;
    end
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                cnt_6<=0;
            else if(cnt_6==CNT_MAX_6-1)begin
                cnt_6<=0;
            end
            else if(en_5_temp==1)
                cnt_6<=cnt_6+1'b1;
        end
    //cnt_6基于使能计算，在en后的时钟上升沿，开始累加
        logic data7_2_vld_temp;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                data7_2_vld_temp<=0;
            else if(cnt_6>=DATA_LANGTH-1 && cnt_6<CNT_MAX_6-1)begin//通过这种方式确定相反区间，直接取反得到需要结果
            
                data7_2_vld_temp<=1;
            end
            else
                data7_2_vld_temp<=0;
        end
    assign data2_vld=(en_5_temp)?~data7_2_vld_temp:0;//组合逻辑切掉不需要的区间
    logic                [WIDTH-1:0]    dout_final               ;
    assign dout_final=data2_temp;
    logic                               data_last                ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                    data_last<=0;
            else if(cnt_6==DATA_LANGTH-2)
                    data_last<=1;
            else
                data_last<=0;
        end
    //case7:生成以一个周期可控的PWM波形
    localparam                          PWM_CYC                     = 100                  ;
    localparam                          HALF_CYC                    = PWM_CYC/2            ;
    logic                               single_pwm               ;
    logic                [$clog2(PWM_CYC)-1:0]cnt_7                    ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                cnt_7<=0;
            else if(en_6)
                cnt_7<=(cnt_7==PWM_CYC-1)?0:cnt_7+1'b1;
        end
    //第一种错误
    // always @(posedge clk or negedge reset)           
    //     begin                                        
    //         if(!reset)                               
    //             single_pwm<=0;                                    
    //         else if(cnt_7>=HALF_CYC-1)                                
    //             single_pwm<=1;                                         
    //         else     
    //             single_pwm<=0;                                
    //     end 
    //第二错误 
    // always @(posedge clk or negedge reset)           
    //     begin                                        
    //         if(!reset)                               
    //             single_pwm<=0;                                    
    //         else if(cnt_7>=HALF_CYC-1)                                
    //             single_pwm<=1;                                         
    //         else if(cnt_7==PWM_CYC-1 || en_6==0)      
    //             single_pwm<=0;                                
    //     end  
      always @(posedge clk or negedge reset)
        begin
            if(!reset)
                single_pwm<=0;
            else if(cnt_7==PWM_CYC-1 || en_6==0)
                single_pwm<=0;
            else if(cnt_7>=HALF_CYC-1)
                single_pwm<=1;
        end
    //case8:设计一个计数器，检测到en=1的时候，cnt0开始计数，最大计数值300，当cnt0达到最大计数的时候，cnt1开始计数，cnt1最大计数值100.
    logic                [  31:0]       cnt_8                    ;
    logic                [  31:0]       cnt_9                    ;
        always @(posedge clk or negedge reset)
            begin
                if(!reset)
                   cnt_8<=0;
                else if(en_0)
                   cnt_8<=(cnt_8=='d300-1)?0:cnt_8+1'b1;
            end
        always @(posedge clk or negedge reset)
            begin
                if(!reset)
                   cnt_9<=0;
                else if(cnt_8=='d299)
                   cnt_9<=cnt_9+1'b1;
                else
                    cnt_9<=cnt_9;                                   //不加会怎么样？                                
            end
    //case9:设计一个计数器，使用（6）中的数据作为输入，设计计数器1，数每一帧多少个数，计数器2，计数输入了多少帧。
    logic                               data2_vld_temp0          ;
        always @(posedge clk)
            begin
                data2_vld_temp0<=data2_vld;
            end
    logic                               data2_vld_p              ;
    logic                               data2_vld_n              ;
    assign                              data2_vld_p                 = ~data2_vld_temp0 && data2_vld;
    assign                              data2_vld_n                 = data2_vld_temp0 && ~data2_vld;
    logic                [  31:0]       cnt_10                   ;
        always @(posedge clk or negedge reset)
            begin
                if(!reset)
                    cnt_10<=0;
                else if(data2_vld_n)begin
                    cnt_10<=0;
                end
                else if(data2_vld)
                    cnt_10<=cnt_10+1'b1  ;
            end
    logic                [  31:0]       cnt_11                   ;
        always @(posedge clk or negedge reset)
            begin
                if(!reset)
                   cnt_11<=0;
                else if(data2_vld_p)
                   cnt_11<=cnt_11+1'b1;
                else
                    cnt_11<=cnt_11;
            end
    //思考：如果我在传输过程中突然中断传输，导致有一帧数据没有完整发送，上述代码还对吗
                                                                                                                          
    //case10:设计一个计数器，满足下面需求，输出dout满足，每4us，输出一个8bit位宽数据，循环发送数据：FF 55 05 01 02 03 04 05 06
        //4us计数器
    localparam                          CNT_4US                     = 400                  ;
    localparam                          SEND_LENGTH                 = 9                    ;
    logic                [$clog2(CNT_4US)-1:0]cnt_12                   ;
    logic                [   2:0]       cnt_13                   ;
    logic                [   7:0]       send_data                ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                cnt_12<=0;
            else
                cnt_12<=(cnt_12==CNT_4US-1)?0:cnt_12+1'b1;
        end
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                    cnt_13<=0;
            else if(cnt_12==CNT_4US-1)
                cnt_13<=(cnt_13==SEND_LENGTH-1)?0:cnt_13+1'b1;
            else
                cnt_13<=cnt_13;
        end
    always_comb begin
        case (cnt_13)
            0: begin send_data=8'hff;end
            1: begin send_data=8'h55;end
            2: begin send_data=8'h05;end
            3: begin send_data=8'h01;end
            4: begin send_data=8'h02;end
            5: begin send_data=8'h03;end
            6: begin send_data=8'h04;end
            7: begin send_data=8'h05;end
            8: begin send_data=8'h06;end
            default: send_data=0;
        endcase
    end
    //思考：在此基础上我还要控制输出的时长                                       
    //case11:设计三个flag信号，每个flag信号持续1us
            // flag0=1,flag1=0,flag2=0,
            // flag0=0,flag1=1,flag2=0,
            // flag0=0,flag1=0,flag2=1   
    localparam                          CNT_3US                     = 300                  ;
    logic                [  15:0]       cnt_14                   ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                cnt_14<=0;
            else
                cnt_14<=(cnt_14==CNT_3US-1)?0:cnt_14+1'b1;
        end
    logic                               flag_cnt0                ;
    logic                               flag_cnt1                ;
    logic                               flag_cnt2                ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                flag_cnt0<=0;
            else if(cnt_14<=99)
                flag_cnt0<=1;
            else
                flag_cnt0<=0;
        end
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                flag_cnt1<=0;
            else if(cnt_14>=100 && cnt_14<200)
                flag_cnt1<=1;
            else
                flag_cnt1<=0;
        end
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                flag_cnt2<=0;
            else if(cnt_14>=200 && cnt_14<300)
                flag_cnt2<=1;
            else
                flag_cnt2<=0;
        end
    //case12:设计一个RTC时钟，当使能输入后，初始时间9：00，计数1小时20分30秒后，输出一个daout=1，    
    localparam                          CNT_S_MAX                   = 60                   ;
    localparam                          CNT_M_MAX                   = 60                   ;
    localparam                          CNT_H_MAX                   = 24                   ;
    logic                [$clog2(CNT_S_MAX)-1:0]cnt_s                    ;
    logic                [$clog2(CNT_M_MAX)-1:0]cnt_m                    ;
    logic                [$clog2(CNT_H_MAX)-1:0]cnt_h                    ;
    always @(posedge clk or negedge reset)
        begin
            if(!reset)
                cnt_s<=0;
            else if(en_0)
                cnt_s<=(cnt_s==CNT_S_MAX-1)?0:cnt_s+1'b1;
            else
                cnt_s<=0;
        end
                                                          
endmodule
