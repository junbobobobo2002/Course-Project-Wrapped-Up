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

function pdf3D = GeneratePDF3D(simResult, simSettings, pltSettings, simResources)
% Generates a 3D PDF over time and amplitude.
% Inputs:
%   - simResult         : Simulation result includes output
%   - simSettings       : Simuation settings
%   - pltSettings       : Plot settings updated from simSettings
%   - simResources      : Struct with crosstalk rational models (rS11, rS12, rS21, rS22)

% Output:
%   - pdf3D             : Generated 3D pdf plot

    output = simResult.output;
    sps    = simSettings.sps;    
    trackPre = simSettings.trackPre;
    trackPost = simSettings.trackPost;
    pdfRange = pltSettings.pdfRange;
    dV = pltSettings.pdfdx;
    dT = 1 / sps;

    % Initialize the 3D PDF matrix
    pdf3D = zeros(sps, length(pdfRange));

    % Find the index of the main cursor (maximum value in dfe_output)
    [~, mainIdx] = max(output);

    % Generate the indices for all cursors
    cursorIndices = (mainIdx - trackPre*sps : sps : mainIdx + trackPost*sps);

    % Ensure we stay within bounds of dfe_output
    cursorIndices = cursorIndices(cursorIndices >= 1 & cursorIndices <= length(output));

    % Time shifts corresponding to oversampling points within one UI
    shift_indices = -floor(sps/2):floor(sps/2);
    
    % Generate Crosstalk pdf
    simResult = GeneratePdfCrosstalk(simResult,simSettings,pltSettings,simResources);
    
    % Generate TX and RX Noise pdf
    simResult = GeneratePdfNoise(simResult,simSettings,pltSettings);

    % === parfor over oversampling phases ===
    parfor t_idx = 1:sps
        % Create local copies of mutable structures
        localSimResult = simResult;
    
        % Shift
        shift = shift_indices(t_idx);
        shiftedIndices = cursorIndices + shift;
        shiftedIndices = shiftedIndices(shiftedIndices >= 1 & shiftedIndices <= length(output));
        localSimResult.cursorValues = output(shiftedIndices);
    
        % ISI, jitter, total pdf
        localSimResult = GeneratePdfISI(localSimResult, simSettings, pltSettings);
        localSimResult = GeneratePdfJitter(localSimResult, simSettings, pltSettings);
        localSimResult = GeneratePdfTotal(localSimResult, simSettings, pltSettings, false);
    
        % Store pdf slice
        localPdfSlice = localSimResult.pdfTotal;
    
        % Store outputs
        pdf3D(t_idx, :) = localPdfSlice;
    end

    total_mass = sum(pdf3D, 'all') * dV * dT;   % Compute full integral
    pdf3D = pdf3D / total_mass;                 % Normalize entire surface
end