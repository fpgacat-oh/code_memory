module fifo_test(
    input                               clk                        ,
    input                               clk_200M                   ,
    input                               reset                      ,
    output               [   7:0]       dout_ping                  ,
    output                              dout_vld                    
);

    // ---------------- 测试数据与节拍 ----------------
    reg                  [   7:0]       cnt_1                    ;
    always@(posedge clk) begin
        if (reset==0) begin
            cnt_1 <= 0;
        end
        else begin
            cnt_1 <= cnt_1 + 1'b1;
        end
    end

    reg                                 data_vld_1               ;
    always@(posedge clk) begin
        if (reset==0) begin
            data_vld_1 <= 0;
        end
        else begin
            data_vld_1 <= 1'b1;
        end
    end

    logic                [   7:0]       din                      ;
    assign                              din                         = cnt_1                ;
    logic                               wr_en                    ;
    assign                              wr_en                       = data_vld_1           ;
    logic                               rd_en                    ;
    logic                               empty                    ;
    logic                [  15:0]       dout                     ;
always@(posedge clk_200M)begin
    if(reset==0)begin
       rd_en<=0;
    end
    else if(cnt_1>=10)begin
        rd_en<=1;
    end
    else
        rd_en<=0;
end

// fifo_8x8_1024 fifo_8x8_1024_inst (
//     .clk                                (clk                       ), // input wire clk
//     .din                                (din                       ), // input wire [7 : 0] din
//     .wr_en                              (wr_en                     ), // input wire wr_en
//     .rd_en                              (rd_en                     ), // input wire rd_en
//     .dout                               (dout                      ), // output wire [7 : 0] dout
//     .full                               (full                      ), // output wire full
//     .empty                              (empty                     ) // output wire empty
// );

fifo_8x16_1024 fifo_8x16_1024_inst (
    .wr_clk                             (clk                       ), // input wire wr_clk
    .rd_clk                             (clk_200M                  ), // input wire rd_clk
    .din                                (din                       ), // input wire [7 : 0] din
    .wr_en                              (wr_en                     ), // input wire wr_en
    .rd_en                              (rd_en                     ), // input wire rd_en
    .dout                               (dout                      ), // output wire [15 : 0] dout
    .full                               (full                      ), // output wire full
    .empty                              (empty                     ) // output wire empty
);


    // reg [31:0] cnt_data;
    // always@(posedge clk) begin
    //     if (reset==0) begin
    //         cnt_data <= 0;
    //     end
    //     else if (data_vld_1) begin
    //         cnt_data <= (cnt_data==32'd2047) ? 0 : cnt_data + 1'b1;
    //     end
    //     else begin
    //         cnt_data <= cnt_data;
    //     end
    // end

    // // ---------------- 写数据：前半写入 fifo_2，后半写入 fifo_3 ----------------
    // reg [31:0] din0;
    // always@(posedge clk) begin
    //     if (reset==0) begin
    //         din0 <= 0;
    //     end
    //     else if (data_vld_1 && cnt_data<=1023) begin
    //         din0 <= cnt_1;
    //     end
    //     else begin
    //         din0 <= 0;
    //     end
    // end

    // reg [31:0] din1;
    // always@(posedge clk) begin
    //     if (reset==0) begin
    //         din1 <= 0;
    //     end
    //     else if (data_vld_1 && (cnt_data>1023 && cnt_data<=32'd2047)) begin
    //         din1 <= cnt_1;
    //     end
    //     else begin
    //         din1 <= 0;
    //     end
    // end

    // reg wr_en0;
    // always@(posedge clk) begin
    //     if (reset==0) begin
    //         wr_en0 <= 0;
    //     end
    //     else if (data_vld_1 && cnt_data<=1023) begin
    //         wr_en0 <= 1'b1;
    //     end
    //     else begin
    //         wr_en0 <= 0;
    //     end
    // end

    // reg wr_en1;
    // always@(posedge clk) begin
    //     if (reset==0) begin
    //         wr_en1 <= 0;
    //     end
    //     else if (data_vld_1 && (cnt_data>1023 && cnt_data<=32'd2047)) begin
    //         wr_en1 <= 1'b1;
    //     end
    //     else begin
    //         wr_en1 <= 0;
    //     end
    // end

    // // ---------------- 读数据：与写反相，读另一块 ----------------
    // reg     rd_en0;
    // wire    empty0;
    // always@(posedge clk) begin
    //     if (reset==0) begin
    //         rd_en0 <= 0;
    //     end
    //     else if (data_vld_1 && (cnt_data>1023 && cnt_data<=32'd2047) && ~empty0) begin
    //         rd_en0 <= 1;
    //     end
    //     else begin
    //         rd_en0 <= 0;
    //     end
    // end

    // reg     rd_en1;
    // wire    empty1;
    // always@(posedge clk) begin
    //     if (reset==0) begin
    //         rd_en1 <= 0;
    //     end
    //     else if (data_vld_1 && cnt_data<=1023 && ~empty1) begin
    //         rd_en1 <= 1;
    //     end
    //     else begin
    //         rd_en1 <= 0;
    //     end
    // end

    // wire [31:0] dout0;
    // wire [31:0] dout1;

    // fifo_2 U1 (
    //     .clk   (clk     ),   // input  wire clk
    //     .din   (din0    ),   // input  wire [31 : 0] din
    //     .wr_en (wr_en0  ),   // input  wire wr_en
    //     .rd_en (rd_en0  ),   // input  wire rd_en
    //     .dout  (dout0   ),   // output wire [31 : 0] dout
    //     .full  (full0   ),   // output wire full
    //     .empty (empty0  )    // output wire empty
    // );

    // fifo_3 U2 (
    //     .clk   (clk     ),   // input  wire clk
    //     .din   (din1    ),   // input  wire [31 : 0] din
    //     .wr_en (wr_en1  ),   // input  wire wr_en
    //     .rd_en (rd_en1  ),   // input  wire rd_en
    //     .dout  (dout1   ),   // output wire [31 : 0] dout
    //     .full  (full1   ),   // output wire full
    //     .empty (empty1  )    // output wire empty
    // );

    // assign dout_ping = (rd_en0==1) ? dout0 : dout1;
    // assign dout_vld  = rd_en0 || rd_en1;

endmodule