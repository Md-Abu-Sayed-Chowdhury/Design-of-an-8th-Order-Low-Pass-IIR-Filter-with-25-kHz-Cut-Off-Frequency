clc; close all; clear all;

%% Define proper quantization and dequantization functions
QBYround_signed = @(x, b) quantizeSigned(x, b);
deQBYround_signed = @(xenc, b) dequantizeSigned(xenc, b);

%% Parameters
fs = 100e3;        % Sampling frequency (Hz)
fc = 25e3;         % Filter cutoff frequency (Hz)
t = 0:1/fs:0.001;   % 10 ms duration
N = length(t);
b = 8;             % Bit width

%% User input for test frequency
disp('=== IIR BUTTERWORTH LOWPASS FILTER TEST ===');
disp(['Sampling frequency: ', num2str(fs/1000), ' kHz']);
disp(['Filter cutoff: ', num2str(fc/1000), ' kHz']);
disp(' ');

% Get frequency from user
while true
    try
        freq_input = input('Enter test frequency in kHz (e.g., 10 for 10kHz): ');
        test_freq = freq_input * 1000; % Convert to Hz
        
        if test_freq <= 0 || test_freq > fs/2
            error('Frequency must be positive and less than Nyquist frequency (50kHz)');
        end
        break;
    catch
        disp('Invalid input. Please enter a valid frequency in kHz.');
    end
end

%% Generate test signal
x = sin(2*pi*test_freq*t);

% Quantization and Encoding
[xq, xenc] = QBYround_signed(x, b);

% Save encoded data
filename = sprintf('matlab_encoded_data_%dkHz.txt', round(test_freq/1000));
fileID = fopen(filename, 'w');
for i = 1:length(xenc)
    fprintf(fileID, '%d\n', xenc(i));
end
fclose(fileID);

% Save original signal for reference
fileID_orig = fopen('matlab_original_signal.txt', 'w');
fprintf(fileID_orig, '%.6f\n', x);
fclose(fileID_orig);

% Dequantization for verification
xdeq = deQBYround_signed(xenc, b);

%% Display test information
max_analog = 1.0;
min_analog = -1.0;
del = (max_analog - min_analog) / (2^b - 1);

disp(' ');
disp('=== TEST PARAMETERS ===');
disp(['Test frequency: ', num2str(test_freq/1000), ' kHz']);
disp(['Bit width: ', num2str(b)]);
disp(['Analog range: [', num2str(min_analog), ', ', num2str(max_analog), ']']);
disp(['Digital range: [-128, 127]']);
disp(['Quantization step size: ', num2str(del, '%.6f')]);

% Predict expected behavior
if test_freq <= fc
    expected_behavior = 'PASS (in passband - should have minimal attenuation)';
    expected_gain = '≈1.0';
else
    expected_behavior = 'ATTENUATE (in stopband - should be heavily attenuated)';
    order = 8; % 8th order Butterworth
    normalized_freq = test_freq / fc;
    expected_attenuation = 20 * order * log10(normalized_freq); % Approximate
    expected_gain = ['≈10^(' num2str(expected_attenuation/20, '%.1f') ') = ≈' num2str(10^(expected_attenuation/20), '%.4f')];
end

disp(['Expected behavior: ', expected_behavior]);
disp(['Expected gain: ', expected_gain]);

%% Plot signals
figure;

% Time domain
subplot(2,2,1);
plot(t*1000, x, 'b', 'LineWidth', 2);
hold on;
plot(t*1000, xdeq, 'r--', 'LineWidth', 1);
title(sprintf('Time Domain: %dkHz Signal', round(test_freq/1000)));
xlabel('Time (ms)');
ylabel('Amplitude');
legend('Original', 'Quantized');
grid on;

% Digital encoding
subplot(2,2,2);
stem(t(1:min(50, length(t)))*1000, xenc(1:min(50, length(t))), 'filled', 'MarkerSize', 3);
title('Digital Encoding (SIGNED)');
xlabel('Time (ms)');
ylabel('Digital Value');
grid on;
ylim([-130 130]);

% Frequency spectrum
subplot(2,2,3);
[Pxx, F] = pwelch(x, [], [], [], fs);
plot(F/1000, 10*log10(Pxx), 'b', 'LineWidth', 2);
hold on;
[Pxx_q, F_q] = pwelch(xdeq, [], [], [], fs);
plot(F_q/1000, 10*log10(Pxx_q), 'r--', 'LineWidth', 1);
title('Frequency Spectrum');
xlabel('Frequency (kHz)');
ylabel('Power (dB)');
legend('Original', 'Quantized');
grid on;
xlim([0 50]);
line([fc/1000 fc/1000], ylim, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1);
text(fc/1000+1, max(ylim)-5, ['Fc = ' num2str(fc/1000) 'kHz'], 'FontSize', 10);

% Quantization error
subplot(2,2,4);
quant_error = x - xdeq;
plot(t*1000, quant_error, 'm', 'LineWidth', 1.5);
title('Quantization Error');
xlabel('Time (ms)');
ylabel('Error');
grid on;
ylim([-del del]);

%% Quantization error analysis
rms_error = sqrt(mean(quant_error.^2));
max_error = max(abs(quant_error));

disp(' ');
disp('=== QUANTIZATION ANALYSIS ===');
disp(['RMS quantization error: ', num2str(rms_error, '%.6f')]);
disp(['Maximum quantization error: ', num2str(max_error, '%.6f')]);
disp(['Theoretical max error (del/2): ', num2str(del/2, '%.6f')]);

%% Wait for Verilog simulation results
disp(' ');
disp('=== INSTRUCTIONS ===');
disp(['1. Run Verilog simulation using: ', filename]);
disp('2. The testbench should generate verilog_output.txt');
disp('3. Press any key to analyze Verilog results...');
pause;

%% Analyze Verilog output
output_filename = 'verilog_output.txt';
if exist(output_filename, 'file')
    % Read Verilog output
    verilog_encoded = load(output_filename);
    
    % Dequantize Verilog output
    verilog_dequantized = deQBYround_signed(verilog_encoded, b);
    
    % Read original signal
    original_signal = load('matlab_original_signal.txt');
    
    % Handle different lengths
    min_length = min(length(original_signal), length(verilog_dequantized));
    
    % Plot comparison
    figure;
    
    % Time domain comparison
    subplot(2,1,1);
    plot(t(1:min_length)*1000, original_signal(1:min_length), 'b', 'LineWidth', 2);
    hold on;
    plot(t(1:min_length)*1000, verilog_dequantized(1:min_length), 'r', 'LineWidth', 1.5);
    title(sprintf('Time Domain: Original vs Verilog Output (%dkHz)', round(test_freq/1000)));
    xlabel('Time (ms)');
    ylabel('Amplitude');
    legend('Input', 'Verilog Output');
    grid on;
    
    % Frequency spectrum comparison
    subplot(2,1,2);
    [Pxx_orig, F_orig] = pwelch(original_signal(1:min_length), [], [], [], fs);
    [Pxx_verilog, F_verilog] = pwelch(verilog_dequantized(1:min_length), [], [], [], fs);
    plot(F_orig/1000, 10*log10(Pxx_orig), 'b', 'LineWidth', 2);
    hold on;
    plot(F_verilog/1000, 10*log10(Pxx_verilog), 'r', 'LineWidth', 1.5);
    title('Frequency Spectrum Comparison');
    xlabel('Frequency (kHz)');
    ylabel('Power (dB)');
    legend('Input', 'Verilog Output');
    grid on;
    xlim([0 50]);
    line([fc/1000 fc/1000], ylim, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1);
    
    % Calculate performance metrics
    if min_length > 100
        steady_start = round(min_length * 0.8);
        steady_range = steady_start:min_length;
        
        input_amplitude = max(abs(original_signal(steady_range)));
        output_amplitude = max(abs(verilog_dequantized(steady_range)));
        gain = output_amplitude / input_amplitude;
        attenuation_db = 20 * log10(gain);
        
        disp(' ');
        disp('=== VERILOG PERFORMANCE ANALYSIS ===');
        disp(['Input amplitude: ', num2str(input_amplitude, '%.4f')]);
        disp(['Output amplitude: ', num2str(output_amplitude, '%.4f')]);
        disp(['Gain: ', num2str(gain, '%.4f')]);
        disp(['Attenuation: ', num2str(attenuation_db, '%.2f'), ' dB']);
        
        % Check if behavior matches expectations
        if test_freq <= fc
            if gain > 0.9
                disp('✓ PASS: Good passband behavior (gain ≈ 1.0)');
            else
                disp('✗ WARNING: Unexpected attenuation in passband');
            end
        else
            if gain < 0.1
                disp('✓ PASS: Good stopband attenuation (gain < 0.1)');
            else
                disp('✗ WARNING: Insufficient stopband attenuation');
            end
        end
    end
    
else
    error([output_filename ' not found. Run Verilog simulation first.']);
end

%% Proper Signed Quantization Function
function [xq, xenc] = quantizeSigned(x, b)
    L = 2^b;
    max_analog = 1.0;
    min_analog = -1.0;
    del = (max_analog - min_analog) / (L - 1);
    
    xq = zeros(1, length(x));
    xenc = zeros(1, length(x), 'int8');
    
    for i = 1:length(x)
        digital_val = round(x(i) / del);
        digital_val = max(-(L/2), min(digital_val, (L/2)-1));
        xenc(i) = digital_val;
        xq(i) = digital_val * del;
    end
end

%% Proper Signed Dequantization Function
function xdeq = dequantizeSigned(xenc, b)
    L = 2^b;
    max_analog = 1.0;
    min_analog = -1.0;
    del = (max_analog - min_analog) / (L - 1);
    
    xdeq = zeros(1, length(xenc));
    
    for i = 1:length(xenc)
        xdeq(i) = double(xenc(i)) * del;
    end
end