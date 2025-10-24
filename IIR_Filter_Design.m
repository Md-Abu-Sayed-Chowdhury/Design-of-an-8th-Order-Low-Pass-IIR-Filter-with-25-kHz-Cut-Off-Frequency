%% Butterworth Lowpass Filter Design with Coefficient Quantization
clc; close all; clear all;
%%
% Filter specifications
fs = 100e3;        % Sampling frequency (Hz)
fc = 25e3;         % Cutoff frequency (Hz)
order = 8;         % Filter order
nbits = 8;         % Coefficient bit width

%% Step 1: Design digital Butterworth filter
[num,den] = butter(order, fc/(fs/2), 'low');

disp('=== ORIGINAL COEFFICIENTS ===');
disp('Original Numerator Coefficients (b):');
fprintf('%.8f ', num);
fprintf('\n');
disp('Original Denominator Coefficients (a):');
fprintf('%.8f ', den);
fprintf('\n');
disp(['Original DC gain: ', num2str(sum(num)/sum(den))]);

%% Step 2: Proper coefficient quantization with unity gain preservation
scaling_factor = 2^(nbits-1)-1;  % 127 for 8-bit Q1.7

% First, normalize the filter to have unity DC gain
dc_gain_orig = sum(num) / sum(den);
num_normalized = num / dc_gain_orig;

% Scale coefficients to fit in Q1.7 format while maintaining relationships
max_coeff = max([abs(num_normalized) abs(den)]);
scale_val = scaling_factor / max_coeff;

% Show coefficients before quantization
num_scaled = num_normalized * scale_val;
den_scaled = den * scale_val;

% Quantize with proper rounding
quant_num = round(num_scaled);
quant_den = round(den_scaled);

% Ensure a0 is exactly scaling_factor (represents 1.0)
quant_den(1) = scaling_factor;

% Now scale numerator to achieve exact unity DC gain
current_dc_gain = sum(quant_num) / sum(quant_den);
unity_scale = 1 / current_dc_gain;
quant_num_unity = round(quant_num * unity_scale);

% Final quantization with unity gain
quant_num = quant_num_unity;
quant_den = quant_den;

%% Step 3: Verify frequency response
[h_orig, w] = freqz(num, den, 1024, fs);
[h_quant, w] = freqz(quant_num/scaling_factor, quant_den/scaling_factor, 1024, fs);

% Calculate phase responses
phase_orig = angle(h_orig) * 180/pi;
phase_quant = angle(h_quant) * 180/pi;

% Plot magnitude and phase responses on same figure
figure;
subplot(2,1,1);
plot(w/1e3, 20*log10(abs(h_orig)), 'b', 'LineWidth', 2);
hold on;
plot(w/1e3, 20*log10(abs(h_quant)), 'r--', 'LineWidth', 1.5);
title('Magnitude Response');
xlabel('Frequency (kHz)');
ylabel('Gain (dB)');
legend('Original', 'Quantized (8-bit Q1.7)');
grid on;

subplot(2,1,2);
plot(w/1e3, phase_orig, 'b', 'LineWidth', 2);
hold on;
plot(w/1e3, phase_quant, 'r--', 'LineWidth', 1.5);
title('Phase Response');
xlabel('Frequency (kHz)');
ylabel('Phase (degrees)');
legend('Original', 'Quantized (8-bit Q1.7)');
grid on;

%% Step 4: Check pole-zero stability
figure;
zplane(quant_num, quant_den);
title('Pole-Zero Plot of Quantized Filter');
grid on;

% Check if filter is stable
poles = roots(quant_den);
if all(abs(poles) < 1)
    disp('Filter is stable after quantization.');
else
    disp('Warning: Filter may be unstable after quantization!');
    disp('Pole magnitudes:');
    disp(abs(poles));
end

%% Step 5: Test filter with different input signals
% Create test signals
t = 0:1/fs:0.01;  % 10 ms duration
f1 = 20e3;        % 10 kHz (in passband)
f2 = 40e3;        % 40 kHz (in stopband)

% Generate signals
sig_10k = sin(2*pi*f1*t);
sig_40k = sin(2*pi*f2*t);
sig_combined = sin(2*pi*f1*t) + sin(2*pi*f2*t);

% Filter the signals using both original and quantized filters
output_orig_10k = filter(num, den, sig_10k);
output_orig_40k = filter(num, den, sig_40k);
output_orig_combined = filter(num, den, sig_combined);

output_quant_10k = filter(quant_num/scaling_factor, quant_den/scaling_factor, sig_10k);
output_quant_40k = filter(quant_num/scaling_factor, quant_den/scaling_factor, sig_40k);
output_quant_combined = filter(quant_num/scaling_factor, quant_den/scaling_factor, sig_combined);

% Plot results for 10 kHz signal
figure;
plot_idx = 1:200;
plot(t(plot_idx)*1000, sig_10k(plot_idx), 'k', 'LineWidth', 1.5);hold on
xlabel('Time (ms)');
ylabel('Amplitude');
grid on;
plot(t(plot_idx)*1000, output_orig_10k(plot_idx), 'b', 'LineWidth', 1.5);hold on
title('Filter Output');
xlabel('Time (ms)');
ylabel('Amplitude');
plot(t(plot_idx)*1000, output_quant_10k(plot_idx), 'r', 'LineWidth', 1.5);
legend('10 kHz Input Signal','Original Filter Output','Quantized Filter Output');
grid on;

% Plot results for 40 kHz signal
figure;
subplot(2,1,1);
plot(t(plot_idx)*1000, sig_40k(plot_idx), 'k', 'LineWidth', 1.5);
title('40 kHz Input Signal');
xlabel('Time (ms)');
ylabel('Amplitude');
grid on;

subplot(2,1,2);
plot(t(plot_idx)*1000, output_orig_40k(plot_idx), 'b', 'LineWidth', 1.5);hold on
plot(t(plot_idx)*1000, output_quant_40k(plot_idx), 'r', 'LineWidth', 1.5);
title('Filter Output');
legend('Original Filter Output','Quantized Filter Output');
xlabel('Time (ms)');
ylabel('Amplitude');
grid on;


% Plot results for combined signal
figure;
subplot(2,1,1);
plot(t(plot_idx)*1000, sig_combined(plot_idx), 'k', 'LineWidth', 1.5);
title('10 kHz + 40 kHz Combined Input Signal');
xlabel('Time (ms)');
ylabel('Amplitude');
grid on;

subplot(2,1,2);
plot(t(plot_idx)*1000, output_orig_combined(plot_idx), 'b', 'LineWidth', 1.5); hold on
plot(t(plot_idx)*1000, output_quant_combined(plot_idx), 'r', 'LineWidth', 1.5);
legend('Original Filter Output','Quantized Filter Output');
title('Filter Output');
xlabel('Time (ms)');
ylabel('Amplitude');
legend('Original Filter Output','Quantized Filter Output');
grid on;
%% Step 6: Display final comparison
disp('=== FINAL COMPARISON ===');
disp('Original vs Quantized Coefficients:');
fprintf('Index\tOriginal b\tQuantized b\tOriginal a\tQuantized a\n');
for i = 1:length(num)
    fprintf('%d\t%.6f\t%d\t%.6f\t%d\n', i, num(i), quant_num(i), den(i), quant_den(i));
end

% Calculate the actual values represented by quantized coefficients
disp('Actual values represented by quantized coefficients:');
fprintf('Quantized b values: ');
fprintf('%.6f ', quant_num/scaling_factor);
fprintf('\n');
fprintf('Quantized a values: ');
fprintf('%.6f ', quant_den/scaling_factor);
fprintf('\n');

% Display signal analysis results
disp('=== SIGNAL ANALYSIS RESULTS ===');
disp('10 kHz signal (passband):');
fprintf('  Original filter gain: %.4f\n', max(output_orig_10k(500:end))/max(sig_10k(500:end)));
fprintf('  Quantized filter gain: %.4f\n', max(output_quant_10k(500:end))/max(sig_10k(500:end)));

disp('40 kHz signal (stopband):');
fprintf('  Original filter attenuation: %.2f dB\n', 20*log10(max(output_orig_40k(500:end))/max(sig_40k(500:end))));
fprintf('  Quantized filter attenuation: %.2f dB\n', 20*log10(max(output_quant_40k(500:end))/max(sig_40k(500:end))));