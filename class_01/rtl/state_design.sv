module state_design(

    input  logic                        clk_100M                   ,
    input  logic                        reset                      ,//low
    input  logic                        key                        ,
    output logic                        led1                       ,
    output logic                        data                        
    );


// case3:设计一个状态机满足以下条件：当按键1次时，led1闪烁，当按键2次时，led2闪烁，当按键3次时，所有led停止闪烁。
//PWM
//CASE
    localparam                          IDLE                        = 0                    ;
    localparam                          LED1                        = 1                    ;
    localparam                          LED2                        = 2                    ;
    localparam                          END_LED                     = 3                    ;    


 

    logic                [   2:0]       state_c                  ;
    logic                [   2:0]       state_n                  ;
 
always@(posedge clk_100M)begin
    if(reset==1'b0)begin
        state_c <=IDLE;
    end
    else begin
        state_c<=state_n;
    end
end

    logic                               idle2led1                ;
    logic                               led12led2                ;
    logic                               led22end                 ;
    logic                               end2idle                 ;
    logic                [   2:0]       cnt_key                  ;
always@(*)begin
    case(state_c)
    IDLE:begin
        if(idle2led1)begin
            state_n=LED1;
        end
        else begin
            state_n=state_c;
        end
    end
    LED1:begin
        if(led12led2)begin
            state_n=LED2;
        end
        else begin
            state_n=state_c;
        end
    end
    LED2:begin
        if(led22end)begin
            state_n=END_LED;
        end
        else begin
            state_n=state_c;
        end
    end
    END_LED:begin
        if(end2idle)begin
            state_n=IDLE;
        end
        else begin
            state_n=state_c;
        end
    end
    default:state_n=IDLE;
    endcase
end

    assign                              idle2led1                   = (state_c==IDLE    )&&(cnt_key==1);
    assign                              led12led2                   = (state_c==LED1    )&&(cnt_key==2);
    assign                              led22end                    = (state_c==LED2    )&&(cnt_key==3);
    assign                              end2idle                    = (state_c==END_LED )&&(1);
    logic                               key_temp                 ;
    always @(posedge clk_100M )
        begin
            key_temp<=key;
        end
    logic                               key_r                    ;
    assign                              key_r                       = ~key_temp && key     ;

    always @(posedge clk_100M )
        begin
            if(!reset)
                cnt_key<=0;
            else if(end2idle)begin
                cnt_key<=0;
            end
            else if(key_r)
                cnt_key<=cnt_key+1'b1;
            else
                cnt_key<=cnt_key;
        end
    logic                [  31:0]       cnt_led1                 ;//1s->0.5s->0.5s*1000*1000*1000/10
    localparam                          CNT_MAX                     = 1000                 ;
    //led1
always@(posedge clk_100M)begin
    if(reset==0)begin
        cnt_led1<=0;
    end
    else if(cnt_led1==CNT_MAX-1)begin
        cnt_led1<=0;
    end
    else if(state_c==LED1 || state_c==LED2)begin
        cnt_led1<=cnt_led1+1'b1;
    end
end

    always @(posedge clk_100M)
        begin
            if(!reset)
                led1<=0;
            else if(end2idle)begin
                led1<=0;
            end
            else if(cnt_led1==CNT_MAX-1)
                 led1<=~led1;
            else
                led1<=led1;
        end
//  led2
logic                [  31:0]       cnt_led2                 ;
    always@(posedge clk_100M)begin
        if(reset==0)begin
        cnt_led2<=0;
    end
    else if(cnt_led2==CNT_MAX-1)begin
        cnt_led2<=0;
    end
    else if(state_c==LED2)begin
        cnt_led2<=cnt_led2+1'b1;
    end
end
    logic                               led2                     ;
    always @(posedge clk_100M)
        begin
            if(!reset)
                led2<=0;
            else if(end2idle)begin
                led2<=0;
            end
            else if(cnt_led2==CNT_MAX-1)
                 led2<=~led2;
            else
                led2<=led2;
        end

endmodule
