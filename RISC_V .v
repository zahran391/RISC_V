module RISC_V #(
    parameter w = 32,
    parameter b = 32
)(
    input  wire         clk,
    input  wire         rst,
    
    // Instruction Memory Interface
    input  wire [w-1:0] INST_OUT,    // التعليمة اللي جاية من بره
    output wire [w-1:0] PC_OUT,      // عنوان التعليمة اللي طالع من الـ PC
    
    // Data Memory Interface
    input  wire [w-1:0] dmem_rdata,  // البيانات المقروءة من الـ Data Memory
    output wire [w-1:0] dmem_addr,   // عنوان الـ Data Memory (خارج من الـ ALU)
    output wire [w-1:0] dmem_wdata,  // البيانات اللي هتتكتب في الميموري
    output wire         mem_re,      // إشارة القراءة
    output wire         mem_wr,      // إشارة الكتابة
    
    // Write-back Output (اختياري للمراقبة)
    output wire [w-1:0] Data_Out
);

    // reg_file
    wire [w-1:0] re_data_1, re_data_2;
    wire         wr_en;

    // alu
    wire [2:0]   OP;
    wire [w-1:0] ALU_OUT;
    wire         ZERO;

    // control units
    wire         ALU_scr;
    wire         mem_2_reg, branch;
    wire [1:0]   ALU_OP;
    wire [1:0]   Imme_Tybe;

    // Immediate generator
    wire [w-1:0] Immediate;

    // adders
    wire [w-1:0] out_1, out_2;

    // muxs
    wire [w-1:0] out_adder, out_reg_file;

    wire A_2_sel;
    assign A_2_sel = branch & ZERO;

    // ربط مخارج الـ Data Memory بالأسلاك الداخلية
    assign dmem_addr  = ALU_OUT;
    assign dmem_wdata = re_data_2;

    PC #(.w(w)) M1 (
        .clk(clk),
        .rst(rst),
        .PC_IN(out_adder),
        .PC_OUT(PC_OUT)
    );

    Register_File #(.w(w), .d(b)) M3 (
        .clk(clk),
        .rst(rst),
        .data_in(Data_Out),
        .wr_en(wr_en),
        .wr_addr(INST_OUT[11:7]),
        .r_addr_1(INST_OUT[19:15]),
        .r_addr_2(INST_OUT[24:20]),
        .re_data_1(re_data_1),
        .re_data_2(re_data_2)
    );

    ALU #(.w(w)) M4 (
        .IN_1(re_data_1),
        .IN_2(out_reg_file),
        .OP(OP),
        .ALU_OUT(ALU_OUT),
        .ZERO(ZERO)
    );

    Control_Unit #(.w(w)) M5 (
        .CON_IN(INST_OUT),
        .wr_en(wr_en),
        .ALU_scr(ALU_scr),
        .mem_2_reg(mem_2_reg),
        .branch(branch),
        .ALU_OP(ALU_OP),
        .Imme_Tybe(Imme_Tybe),
        .mem_re(mem_re),
        .mem_wr(mem_wr)
    );

    Immediate_Generator #(.w(w)) M7 (
        .Imme_IN(INST_OUT),
        .Imme_Tybe(Imme_Tybe),
        .Immediate(Immediate)
    );

    Adder_1 #(.w(w)) M8 (
        .PC_IN(PC_OUT),
        .out(out_1)
    );

    Adder_2 #(.w(w)) M9 (
        .PC_IN(PC_OUT),
        .immediate(Immediate),
        .out(out_2)
    );

    ALU_Control MA (
        .ALU_OP(ALU_OP),
        .funct3(INST_OUT[14:12]),
        .funct7(INST_OUT[31:25]),
        .OP(OP)
    );

    MUX #(.w(w)) MB (
        .A(out_2),
        .B(out_1),
        .sel(A_2_sel),
        .out(out_adder)
    );

    MUX #(.w(w)) MC (
        .A(Immediate),
        .B(re_data_2),
        .sel(ALU_scr),
        .out(out_reg_file)
    );

    MUX #(.w(w)) MD (
        .A(dmem_rdata),
        .B(ALU_OUT),
        .sel(mem_2_reg),
        .out(Data_Out)
    );

endmodule
