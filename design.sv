module IIR_Butterworth_Lowpass(
  output wire signed [7:0] Data_out,  // Changed to wire
  input wire signed [7:0] Data_in,
  input wire clock, reset
);
    parameter order = 8;
    parameter word_size = 32; // Reduced to 32-bit (64-bit is excessive)
    
    // Coefficients should be normalized properly
    // These are example coefficients for 8th order Butterworth
    parameter signed [15:0] b0 = 16'sd001; 
    parameter signed [15:0] b1 = 16'sd009; 
    parameter signed [15:0] b2 = 16'sd032; 
    parameter signed [15:0] b3 = 16'sd064; 
    parameter signed [15:0] b4 = 16'sd080; 
    parameter signed [15:0] b5 = 16'sd064; 
    parameter signed [15:0] b6 = 16'sd032; 
    parameter signed [15:0] b7 = 16'sd009; 
    parameter signed [15:0] b8 = 16'sd001; 

  	parameter signed [15:0] a0 = 16'sd127; // Normalization factor
    parameter signed [15:0] a1 = 16'sd0;
    parameter signed [15:0] a2 = 16'sd127; 
    parameter signed [15:0] a3 = 16'sd0; 
    parameter signed [15:0] a4 = 16'sd35; 
    parameter signed [15:0] a5 = 16'sd0; 
    parameter signed [15:0] a6 = 16'sd2; 
    parameter signed [15:0] a7 = 16'sd0; 
    parameter signed [15:0] a8 = 16'sd0; 

    // Delay registers
    reg signed [word_size-1:0] x_delay [0:order];
    reg signed [word_size-1:0] y_delay [0:order];
    
    // Intermediate results
    wire signed [word_size+15:0] feedforward;
    wire signed [word_size+15:0] feedback;
    wire signed [word_size-1:0] combined;
    
    // Sign-extend input
    wire signed [word_size-1:0] data_in_extended;
    assign data_in_extended = {{(word_size-8){Data_in[7]}}, Data_in};
    
    // Feedforward path
    assign feedforward = (b0 * x_delay[0]) + 
                        (b1 * x_delay[1]) + 
                        (b2 * x_delay[2]) + 
                        (b3 * x_delay[3]) + 
                        (b4 * x_delay[4]) + 
                        (b5 * x_delay[5]) + 
                        (b6 * x_delay[6]) + 
                        (b7 * x_delay[7]) + 
                        (b8 * x_delay[8]);
    
    // Feedback path
    assign feedback = (a1 * y_delay[1]) + 
                     (a2 * y_delay[2]) + 
                     (a3 * y_delay[3]) + 
                     (a4 * y_delay[4]) + 
                     (a5 * y_delay[5]) + 
                     (a6 * y_delay[6]) + 
                     (a7 * y_delay[7]) + 
                     (a8 * y_delay[8]);
    
    // IIR difference equation: y[n] = (b*x - a*y) / a0
    assign combined = (feedforward - feedback) >>> 8; // Divide by 256
    
    // Output with saturation
    assign Data_out = (combined > 127) ? 8'sd127 :
                     (combined < -128) ? -8'sd128 :
                     combined[7:0];
    
    integer k;
    
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            for (k = 0; k <= order; k = k + 1) begin
                x_delay[k] <= 0;
                y_delay[k] <= 0;
            end
        end else begin
            // Update input delay line
            x_delay[0] <= data_in_extended;
            for (k = 1; k <= order; k = k + 1)
                x_delay[k] <= x_delay[k-1];
            
            // Update output delay line
            y_delay[0] <= combined;
            for (k = 1; k <= order; k = k + 1)
                y_delay[k] <= y_delay[k-1];
        end
    end
endmodule