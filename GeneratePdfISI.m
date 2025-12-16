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

function simResult = GeneratePdfISI(simResult, simSettings, pltSettings)
% Generates the residual ISI PDF by convolving individual pre-cursor and post-cursor PDFs
% Inputs:
%   - simResult         : Simulation Results
%   - simSettings       : Simulation Settings
%   - pltSettings       : Plot Settings
%
% Output:
%   - pdfISI            : Generated ISI PDF (vector)

    cursorValues = simResult.cursorValues;
    pam = simSettings.pam;
    pdfRange = pltSettings.pdfRange;

    % Skip main cursor
    sigma = sum(cursorValues.^2) - max(cursorValues)^2;

    % Scale sigma by PAM levels and main cursor value
    sigma = sqrt(1/3 * (pam+1)/(pam-1) * sigma);
    pdfISI = normpdf(pdfRange, 0, sigma);

    simResult.pdfISI = pdfISI;
end