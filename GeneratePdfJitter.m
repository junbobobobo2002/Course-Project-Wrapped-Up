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

function simResult = GeneratePdfJitter(simResult, simSettings, pltSettings)
% Generates jitter PDFs for each PAM transition level (outer to inner).
% Returns a cell array: pdfJitter{1}, pdfJitter{2}, ..., pdfJitter{pam/2}

    % === Extract settings ===
    pdfRange         = pltSettings.pdfRange;
    output           = simResult.output;
    jitterSampling   = simSettings.jitterSampling;
    UI               = 1 / simSettings.dataRate;
    ts               = simSettings.ts;
    diracSeparation  = simSettings.diracSeparation;
    sps              = simSettings.sps;
    trackPre         = simSettings.trackPre;
    trackPost        = simSettings.trackPost;
    pam              = simSettings.pam;

    % === Main tap ===
    [~, mainIdx] = max(output);

    % === Cursor indices ===
    totalTaps = trackPre + 1 + trackPost;
    center = trackPre + 1;
    cursorIndices = nan(1, totalTaps);
    cursorIndices(center) = mainIdx;

    for k = 1:trackPre
        idx = mainIdx - k * sps;
        if idx >= 1
            cursorIndices(center - k) = idx;
        end
    end
    for k = 1:trackPost
        idx = mainIdx + k * sps;
        if idx <= length(output)
            cursorIndices(center + k) = idx;
        end
    end
    cursorIndices = cursorIndices(~isnan(cursorIndices));

    % === Slopes ===
    d_output_dt = gradient(output, ts);
    baseSlope = sqrt(sum(abs(d_output_dt(cursorIndices)).^2));  % full-scale transition slope

    % === Level scaling factors for each unique transition (outer to inner) ===
    halfLevels = ceil(pam / 2);
    scaleVec = (pam - 1 - 2 * (0:halfLevels-1)) / (pam - 1);  % e.g., [1, 1/3] for PAM-4

    % === Precompute ===
    dx = mean(diff(pdfRange));
    pdfJitter = cell(1, halfLevels);

    for i = 1:halfLevels
        levelScale = scaleVec(i);

        % Voltage std for this transition level
        sigma_v = jitterSampling * UI * baseSlope * levelScale;

        % Gaussian PDF
        if sigma_v == 0
            [~, idx] = min(abs(pdfRange));
            pdfGauss = zeros(size(pdfRange)); pdfGauss(idx) = 1 / dx;
        else
            pdfGauss = normpdf(pdfRange, 0, sigma_v);
        end
        

        % Dirac delta shift (in voltage domain)
        eff_slope = baseSlope * levelScale;
        diracShiftVolt = (diracSeparation * UI / 2) * eff_slope;

        [~, idx1] = min(abs(pdfRange - (-diracShiftVolt)));
        [~, idx2] = min(abs(pdfRange - ( diracShiftVolt)));

        pdfDirac1 = zeros(size(pdfRange)); pdfDirac1(idx1) = 1 / dx;
        pdfDirac2 = zeros(size(pdfRange)); pdfDirac2(idx2) = 1 / dx;

        % Convolve: Gaussian * Dirac1 * Dirac2
        tmp = conv(pdfGauss, pdfDirac1, 'same') * dx;
        tmp = conv(tmp, pdfDirac2, 'same') * dx;

        % Normalize
        pdfJitter{i} = tmp / (sum(tmp) * dx);
    end

    simResult.pdfJitter = pdfJitter;
end
