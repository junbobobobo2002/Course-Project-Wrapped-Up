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

function simResult = ApplyReceiverBW(simResult)
% Applies a 4th-order Butterworth low-pass filter to model the receiver bandwidth limitation.
%
% INPUTS:
%   simResult.Yf                 - Input signal in frequency domain
%   simResult.rxBW               - Cutoff frequency (Hz)
%
% OUTPUT:
%   simResult.H_bw               - Transfer function
%   simResult.Yf                 - Equalized signal in frequency domain
%   simResult.output             - Equalized signal in time domain

    % Backup previous output
    simResult.outputPrevious = simResult.output;

    % Extract parameters
    Yf = simResult.Yf;
    x = simResult.fftFreqs(:) / simResult.rxBW;

    % 4th-order Butterworth
    H_bw = 1 ./ (1 - 3.4142 * x.^2 + x.^4 + 1j * 2.6131 * (x - x.^3));
    Yf = Yf .* H_bw;
    simResult.H_bw = H_bw;
    simResult.Yf = Yf;

    % Apply filter to signals
    simResult.output = real(ifft(Yf));
end

% function simResult = ApplyReceiverBW(simResult, simSettings)
% % GPU-accelerated 4th-order Butterworth low-pass filter
% 
%     % Backup previous output
%     simResult.outputPrevious = simResult.output;
% 
%     % Extract parameters
%     output = simResult.output;  % Assumed to be gpuArray
%     ts = simSettings.ts;
%     fc = simResult.receiverBW;
% 
%     % Design Butterworth filter (on CPU)
%     nyquist_freq = 1 / (2 * ts);
%     Wn = fc / nyquist_freq;
%     [b, a] = butter(4, Wn);
% 
%     % Move coefficients to GPU
%     b_gpu = gpuArray(b);
%     a_gpu = gpuArray(a);
% 
%     % Apply filter on GPU
%     simResult.output = filter(b_gpu, a_gpu, output);
% end
