// Self-checking testbench. Reads cases from a CSV file: vvp sim.out +CSV=<file>
// Missing or non-binary values are rejected and never driven into the design.
// Optional: +OUT=<file> writes a comparison CSV, +VCD=<file> writes a waveform.
`timescale 1ns/1ps

module tb_controller;
    reg clk = 1'b0, reset = 1'b1, enable = 1'b0, input_a = 1'b0, input_b = 1'b0;
    wire q;

    controller dut (.clk(clk), .reset(reset), .enable(enable),
                    .input_a(input_a), .input_b(input_b), .q(q));

    always #5 clk = ~clk;

    reg [8*256-1:0] path;
    reg [8*80-1:0]  header;
    reg [8*16-1:0]  id;
    reg [7:0]       val [0:5];
    integer         len [0:5];
    integer         fd, ch, line, field, i, rows, errors, timing_errors;
    reg [15:0]      seen;
    reg [8*256-1:0] out_path, vcd_path;
    integer         out;

    function [8*16-1:0] field_name(input integer n);
        case (n)
            1: field_name = "reset";
            2: field_name = "enable";
            3: field_name = "input_a";
            4: field_name = "input_b";
            5: field_name = "expected_output";
            default: field_name = "case_id";
        endcase
    endfunction

    task apply_row;
        reg expected;
        reg [3:0] combo;
        begin
            expected = (val[5] == "1");
            combo = {val[1] == "1", val[2] == "1", val[3] == "1", val[4] == "1"};
            @(negedge clk);
            {reset, enable, input_a, input_b} = combo;
            @(posedge clk); #1;
            rows = rows + 1;
            seen[combo] = 1'b1;
            if (q !== expected) errors = errors + 1;
            $display("%0s reset=%b enable=%b a=%b b=%b expected=%b observed=%b %0s",
                     id, reset, enable, input_a, input_b, expected, q,
                     (q === expected) ? "PASS" : "FAIL");
            if (out != 0)
                $fwrite(out, "%0s,%b,%b,%b,%b,%b,%b,%0s\n",
                        id, reset, enable, input_a, input_b, expected, q,
                        (q === expected) ? "PASS" : "FAIL");
        end
    endtask

    task check_q(input expected);
        begin
            if (q !== expected) timing_errors = timing_errors + 1;
            $display("t=%0t reset=%b clk=%b expected_q=%b observed_q=%b",
                     $time, reset, clk, expected, q);
        end
    endtask

    initial begin
        rows = 0; errors = 0; timing_errors = 0; seen = 16'h0000;
        out = 0;
        if ($value$plusargs("VCD=%s", vcd_path)) begin
            $dumpfile(vcd_path);
            $dumpvars(0, tb_controller);
        end
        if ($value$plusargs("OUT=%s", out_path)) begin
            out = $fopen(out_path, "w");
            if (out != 0)
                $fwrite(out, "case_id,reset,enable,input_a,input_b,expected_output,observed_output,result\n");
        end
        if (!$value$plusargs("CSV=%s", path)) path = "data/practice-data.csv";
        fd = $fopen(path, "r");
        if (fd == 0) begin
            $display("REJECTED: cannot open input file");
            $finish;
        end

        header = 0;
        ch = $fgetc(fd);
        while (ch != -1 && ch != 10) begin
            if (ch != 13) header = {header[8*79-1:0], ch[7:0]};
            ch = $fgetc(fd);
        end
        if (header != "case_id,reset,enable,input_a,input_b,expected_output") begin
            $display("REJECTED: header does not match");
            $finish;
        end

        line = 1;
        ch = $fgetc(fd);
        while (ch != -1) begin
            line = line + 1;
            field = 0;
            id = 0;
            for (i = 0; i < 6; i = i + 1) begin len[i] = 0; val[i] = 0; end

            while (ch != -1 && ch != 10) begin
                if (ch == ",") field = field + 1;
                else if (ch != 13 && field < 6) begin
                    if (field == 0) id = {id[8*15-1:0], ch[7:0]};
                    if (len[field] == 0) val[field] = ch[7:0];
                    len[field] = len[field] + 1;
                end
                ch = $fgetc(fd);
            end

            if (field != 5) begin
                $display("REJECTED: line %0d: wrong number of columns", line);
                $finish;
            end
            for (i = 0; i < 6; i = i + 1) begin
                if (len[i] == 0) begin
                    $display("REJECTED: line %0d: %0s is missing", line, field_name(i));
                    $finish;
                end
                if (i > 0 && (len[i] != 1 || (val[i] != "0" && val[i] != "1"))) begin
                    $display("REJECTED: line %0d: %0s is not 0 or 1", line, field_name(i));
                    $finish;
                end
            end

            apply_row;
            ch = $fgetc(fd);
        end
        $fclose(fd);
        if (out != 0) $fclose(out);

        if (rows == 16 && errors == 0 && seen == 16'hFFFF)
            $display("NORMAL: PASS 16/16 rows and all 16 combinations");
        else
            $display("NORMAL: FAIL rows=%0d errors=%0d seen=%h", rows, errors, seen);

        // Reset must act only at a rising edge.
        @(negedge clk); {reset, enable, input_a, input_b} = 4'b0111;
        @(posedge clk); #1; check_q(1'b1);
        @(negedge clk); reset = 1'b1; #1; check_q(1'b1);
        @(posedge clk); #1; check_q(1'b0);
        if (timing_errors == 0) $display("TIMING: PASS");
        else $display("TIMING: FAIL errors=%0d", timing_errors);
        $finish;
    end
endmodule
