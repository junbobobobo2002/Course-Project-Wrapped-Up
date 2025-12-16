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

function simResult = GeneratePDF2D(simResult, simSettings, pltSettings, simResources)
% Generates and displays a 2-D PDF over amplitude
% Inputs:
%   - simResult         : Simulation result includes output
%   - simSettings       : Simuation settings
%   - pltSettings       : Plot settings updated from simSettings
%   - simResources      : Struct with crosstalk rational models (rS11, rS12, rS21, rS22)
%
% Output:
%   - simResult         : Updated simulation result with all the 2D pdfs

    % Generate and plot 2-D PDFs
    % Generate ISI pdf
    simResult = GeneratePdfISI(simResult, simSettings, pltSettings);
    
    % Generate Crosstalk pdf
    simResult = GeneratePdfCrosstalk(simResult, simSettings, pltSettings, simResources);
    
    % Generate TX and RX Noise pdf
    simResult = GeneratePdfNoise(simResult, simSettings, pltSettings);
    
    % Generate Jitter pdf
    simResult = GeneratePdfJitter(simResult, simSettings, pltSettings);
    
    % Generate Total pdf
    simResult = GeneratePdfTotal(simResult, simSettings, pltSettings, true);
end

