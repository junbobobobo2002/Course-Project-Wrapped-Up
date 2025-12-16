% =========================================================================
%  WireOpt: High-Speed Wireline Link Optimization and Performance Assessment
%  Copyright (C) 2025  Junbo Wang and Ali Sheikholeslami
%
%  This file is part of the WireOpt project for the ECE2500 MEng Project
%  at the University of Toronto.
%
%  WireOpt is free software: you can redistribute it and/or modify
%  it under the terms of the GNU General Public License as published by
%  the Free Software Foundation, either version 3 of the License, or
%  (at your option) any later version.
%
%  WireOpt is distributed in the hope that it will be useful,
%  but WITHOUT ANY WARRANTY; without even the implied warranty of
%  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
%  GNU General Public License for more details.
%
%  You should have received a copy of the GNU General Public License
%  along with WireOpt. If not, see <https://www.gnu.org/licenses/>.
%
%  DISCLAIMER:
%  This project (WireOpt) is created by Junbo Wang and Ali Sheikholeslami
%  as part of Junbo’s ECE2500 MEng Project at the University of Toronto.
%  It is a beta version and has not been fully tested for stability.
%  It may contain bugs. You are welcome to correct issues yourself or
%  kindly report them to: wireopt@gmail.com
% =========================================================================

function simResult = GenerateInput(simSettings, should_plot)
% GENERATE_INPUT Generates a single-bit pulse input signal for time-domain simulation
%
% INPUTS:
%   simSettings.dataRate        - Data rate (Hz)
%   simSettings.sps  - Number of samples per symbol
%   simSettings.numSamples      - Total number of samples
%   should_plot                 - If true, plot the generated signal
%
% OUTPUTS:
%   output                      - Time-domain signal (vector)
%   Yf                          - Frequency-domain signal (vector)

    dataRate   = simSettings.dataRate;
    sps        = simSettings.sps;
    numSamples = simSettings.numSamples;
    ts         = simSettings.ts;

    % Generate FFT frequency vector (unshifted, matches fft() ordering)
    Fs = 1 / ts;                  % sampling frequency
    df = Fs / numSamples;         % frequency resolution
    k  = (0:numSamples-1)';       % FFT bin indices
    fpos = (0:floor(numSamples/2))' * df;
    fftFreqs = k * df;

    % Wrap bins above Nyquist to negative frequencies
    fftFreqs(k >= ceil(numSamples/2)) = fftFreqs(k >= ceil(numSamples/2)) - Fs;
    simResult.fpos = fpos;
    simResult.fftFreqs = fftFreqs;
    
    % Time vector
    outputTime = double((1:numSamples)') * ts;

    % Generate symbol sequence: all 0s except one pulse at position 1
    input_symbols = zeros(ceil(numSamples / sps), 1);
    input_symbols(10) = 1;

    % Expand to continuous-time input signal
    input = kron(input_symbols, ones(sps, 1));
    
    simResult.Yf = fft(input, numSamples);
    simResult.input = input;    % This will be used as the time-domain excitation for crosstalk simulation
    simResult.output = input;
    simResult.outputTime = outputTime;

    % Optional plotting
    if should_plot
        pulseWidth = 1 / dataRate;
        figure;
        plot(outputTime(1:sps * 5) * 1e9, input(1:sps * 5), 'LineWidth', 2);
        title([num2str(dataRate * 1e-9), ' Gbps Input Signal'], 'FontSize', 12);
        ylabel('Input signal');
        xlabel('Time (ns)');
        axis([-inf, inf, -0.5, 1.5]);
        hold on;

        % Symbol cursor lines
        symbol_times = ((0:4) + 0.5) * pulseWidth * 1e9;
        for t = symbol_times
            xline(t, 'Color', [0.5, 0.5, 0.5]);
        end
        hold off;
    end
end