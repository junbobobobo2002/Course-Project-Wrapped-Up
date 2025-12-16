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

function simResult = ApplyFFE(simResult, tapsFFE, simSettings)
% Applies the optimized FFE taps to the main signal.
%
% INPUTS:
%   simResult.output              - Main channel response signal
%   tapsFFE                       - Optimized FFE tap coefficients
%   simSettings.sps               - Number of samples per symbol (UI)
%
% OUTPUT:
%   simResult                     - Updated simResult with FFE-applied signals

    % Backup current output
    simResult.outputPrevious = simResult.output;
    N_fft = length(simResult.output);

    % Upsample FFE taps to match oversampling rate
    sps = simSettings.sps;
    tapsFFE_upsampled = zeros(1, (length(tapsFFE) - 1) * sps + 1);
    tapsFFE_upsampled(1:sps:end) = tapsFFE;

    % Apply FFE to main signal
    output_full = conv(simResult.output, tapsFFE_upsampled);
    simResult.output = output_full(1:N_fft);
end

% function simResult = ApplyFFE(simResult, tapsFFE, simSettings)
% % GPU-accelerated FFE application to oversampled waveform
% 
%     % Backup current output
%     simResult.outputPrevious = simResult.output;
% 
%     % Ensure GPU input
%     output = simResult.output;                     % already on GPU
%     tapsFFE = gpuArray(tapsFFE);                   % convert taps to GPU
%     sps = simSettings.sps;
% 
%     % Upsample taps to match oversampling rate
%     upLen = (length(tapsFFE) - 1) * sps + 1;
%     tapsFFE_upsampled = gpuArray.zeros(1, upLen);
%     tapsFFE_upsampled(1:sps:end) = tapsFFE;
% 
%     % Apply convolution on GPU
%     simResult.output = conv(output, tapsFFE_upsampled, 'same');
% end
