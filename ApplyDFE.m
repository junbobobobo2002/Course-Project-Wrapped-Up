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

function simResult = ApplyDFE(simResult,simSettings)
% Applies Decision Feedback Equalizer (DFE) to cancel post-cursor ISI with continuous-time signal correction.
%
% INPUTS:
%   simResult.output                - RX FFE output signal (vector)
%   simResult.eq.thresh             - Decision threshold
%   simResult.eq.tapsDFE            - Vector of post-cursor tap coefficients
%   simSettings.sps      - Number of samples per symbol (sampling rate control)
%
% OUTPUT:
%   outputDFE                       - Continuous-time DFE output signal
    
    % Backup current output
    simResult.outputPrevious = simResult.output;

    output = simResult.output;
    thresh = simResult.eq.thresh;
    tapsDFE = simResult.eq.tapsDFE;
    sps = simSettings.sps;

    % Backup current output
    simResult.outputPrevious = simResult.output;

    % Initialize output signal
    outputDFE = output;

    % Initialize detected symbol array
    detected_symbols = zeros(size(output));
    
    % Align the sampling point with the main cursor
    [~,mainIdx] = max(output);
    n_start = mod(mainIdx, sps);

    % Ensure valid index (at least 1)
    if n_start == 0
        n_start = sps;
    end
    
    % DFE Iterative Calculation
    for n = n_start:sps:length(output)
        % Decision device with threshold
        if outputDFE(n) > thresh
            detected_symbols(n) = 1;
            % disp(n);   % This should be the main cursor
        else
            detected_symbols(n) = -1;
        end

        % DFE in discrete time
        for k = 1:length(tapsDFE)
            delayed_idx = n + (k-1/2) * sps;  % Delay by k*UI
            if delayed_idx <= length(output) && detected_symbols(n) == 1
                % Spread correction effect over symbol interval
                idx_range = delayed_idx : min(delayed_idx + sps - 1, length(output));
                outputDFE(idx_range) = outputDFE(idx_range) - tapsDFE(k) * detected_symbols(n);
            end
        end
    end
    simResult.output = outputDFE;
end
