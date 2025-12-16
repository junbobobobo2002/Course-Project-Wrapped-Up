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

function GenerateBathtub(simSettings, simResult)
% GenerateBathtub - Plot SER bathtub curves for each eye using 3D PDF
%
% Inputs:
%   - simSettings:   Struct with pdf3D, PAM level, pdf range, dx, etc.
%   - simResult:     Struct with .output used to extract mainCursor

    % === Axes ===
    samplesPerSymb = simSettings.samplesPerSymb;
    X = linspace(-0.5, 0.5, samplesPerSymb);        % Time axis (UI)
    Y = simSettings.pdfRange * 1e3;                 % Amplitude axis (mV)
    dx = simSettings.pdfdx * 1e3;                   % Bin width in mV
    pam = simSettings.pam;
    pdf3D = simResult.pdf3D;

    % === Compute true voltage levels from output ===
    mainCursor = max(simResult.output);
    levels = linspace(-mainCursor, mainCursor, pam) * 1e3;  % mV
    decisionBoundaries = 0.5 * (levels(1:end-1) + levels(2:end));  % mV

    % === Compute SER for each eye (region between boundaries) ===
    nEyes = pam - 1;
    SER = zeros(nEyes, samplesPerSymb);

    % Extend decision boundaries to full range
    eyeBoundaries = [-Inf, decisionBoundaries, Inf];
    
    for t = 1:samplesPerSymb
        pdf_slice = pdf3D(t, :) / (sum(pdf3D(t, :)) * dx);  % Normalize to unit mass
        cdf_slice = cumsum(pdf_slice) * dx;
    
        for eye = 1:nEyes
            lowB = eyeBoundaries(eye);
            highB = eyeBoundaries(eye+1);
    
            % Get bin indices in voltage axis
            lowIdx = find(Y >= lowB, 1, 'first');
            highIdx = find(Y >= highB, 1, 'first');
    
            % Guard against boundaries that fall outside Y range
            if isempty(lowIdx), lowIdx = 1; end
            if isempty(highIdx), highIdx = length(Y); end
    
            % SER = probability outside [lowB, highB]
            SER(eye, t) = 1 - (cdf_slice(highIdx) - cdf_slice(lowIdx));
        end
    end

    % === Plot Bathtub Curves ===
    colors = lines(nEyes);
    figure;
    for i = 1:nEyes
        subplot(nEyes, 1, i);
        semilogy(X, SER(i,:), 'LineWidth', 1.5, 'Color', colors(i,:));
        hold on;

        % Find opening at target SER (e.g. simSettings.targetSER)
        targetSER = simSettings.targetSER;
        idx = find(SER(i,:) < targetSER);
        if ~isempty(idx)
            left = X(idx(1));
            right = X(idx(end));
            opening = right - left;

            % Annotate opening
            plot([left, right], [targetSER, targetSER], 'ko', 'MarkerSize', 5, 'MarkerFaceColor', 'w');
            text(mean([left, right]), targetSER * 2, sprintf('%.3f UI', opening), ...
                'HorizontalAlignment', 'center', 'FontSize', 10, 'Interpreter', 'latex');
        end

        ylabel('SER');
        ylim([1e-6, 1]);
        xlim([-0.5, 0.5]);
        grid on;
        legend(sprintf('Eye %d', i), 'Location', 'northeast', 'Interpreter', 'latex');
        if i == nEyes
            xlabel('Eye Opening (UI)');
        end
    end
end
