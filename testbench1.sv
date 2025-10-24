`timescale 1ns/1ps 
module IIR_Butterworth_Lowpass_tb; 
  reg clk=0; 
  reg rst; 
  reg signed [7:0] x_in; 
  wire signed [7:0] y_out;
  
  // Clock parameters
  parameter CLK_PERIOD = 10000; // 10ns period = 100 MHz
  parameter CLK_HALF_PERIOD = CLK_PERIOD / 2;
  
  // File handling variables
  integer file_handle;
  integer scan_result;
  integer encoded_value;
  integer index = 0;
  reg file_reading_complete = 0;
  
  // Output file handle
  integer output_file;
  
  // Instantiate the filter 
  IIR_Butterworth_Lowpass dut ( 
    .clock(clk), 
    .reset(rst), 
    .Data_in(x_in), 
    .Data_out(y_out) 
  ); 
  
  // Clock generation - 100 MHz
  always #CLK_HALF_PERIOD clk = ~clk;
  
  // Test stimulus 
  initial begin 
    // Open the MATLAB signed data file
    file_handle = $fopen("matlab_encoded_data.txt", "r");
    if (file_handle == 0) begin
      $display("Error: Could not open matlab_encoded_data.txt");
      $display("Make sure you ran the MATLAB code to generate the data file");
      $stop;
    end
    
    // Open output file for writing
    output_file = $fopen("verilog_output.txt", "w");
    if (output_file == 0) begin
      $display("Error: Could not open verilog_output.txt for writing");
      $stop;
    end
    
    rst = 1; 
    x_in = 0; 
    #100000; // Longer reset period
    rst = 0; 
    
    $display("Starting 100 MHz simulation at time %0t ns", $time);
    $display("Reset released at time %0t ns", $time);
    $display("Reading data from file...");
    
    // Read and apply encoded data from MATLAB file
    while (!$feof(file_handle)) begin
      scan_result = $fscanf(file_handle, "%d\n", encoded_value);
      if (scan_result == 1) begin // Successfully read a value
        x_in = encoded_value;
        #CLK_PERIOD; // Wait for one clock cycle (10ns)
        index = index + 1;
        
        // Write output to file
        $fdisplay(output_file, "%d", y_out);
        
        // Display progress every 10 samples with signed format
        if (index % 10 == 0) begin
          $display("Sample %0d: Input = %+d, Output = %+d", index, $signed(x_in), $signed(y_out));
        end
      end
    end
    
    $fclose(file_handle);
    file_reading_complete = 1;
    x_in = 0; // Set input to zero after reading file
    
    // Continue writing outputs for a while after input ends
    for (int i = 0; i < 20; i = i + 1) begin
      #CLK_PERIOD;
      $fdisplay(output_file, "%d", y_out);
    end
    
    $fclose(output_file);
    
    $display("Finished reading all %0d samples at time %0t ns", index, $time);
    $display("Output saved to verilog_output.txt");
    $display("Final output: %+d", $signed(y_out));
    
    // Continue simulation with zero input
    #320000; // Wait longer to observe filter settling
    $display("Simulation completed at time %0t ns", $time);
    $stop; 
  end 
  
  // Keep input at zero after file reading is complete
  always @(posedge clk) begin
    if (file_reading_complete) begin
      x_in <= 0;
    end
  end
  
  // Real-time monitoring of output with signed display
  always @(posedge clk) begin
    if (rst == 0) begin
      if (file_reading_complete) begin
        $display("[%0t ns] Post-file: Input = 0 -> Output = %+d", $time, $signed(y_out));
      end else if (index > 0) begin
        $display("[%0t ns] Input: %+d -> Output: %+d", $time, $signed(x_in), $signed(y_out));
      end
    end
  end
  
  // Monitor filter behavior during simulation
  initial begin
    #105000; // Wait just after reset
    $display("=== FILTER BEHAVIOR MONITOR ===");
    
    // Schedule periodic status updates
    #1000000; $display("=== Simulation progressing... ===");
    #2000000; $display("=== Simulation still running... ===");
    #3000000; $display("=== Observing filter response... ===");
  end
  
  // VCD dump setup 
  initial begin 
    $dumpfile("dump.vcd");      // Output file 
    $dumpvars(0, IIR_Butterworth_Lowpass_tb); // Dump testbench signals
    $dumpvars(1, dut); // Dump all signals in DUT
  end 
endmodule