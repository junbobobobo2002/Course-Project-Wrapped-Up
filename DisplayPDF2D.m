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

function DisplayPDF2D(simResult, pltSettings, parent)
    % Displays 2D PDFs in a 2x4 layout where the total signal spans both rows of the rightmost column.

    pdfRange  = pltSettings.pdfRange;
    amplitude = pdfRange * 1e3;

    % Extract PDFs
    pdfMainCursor = simResult.pdfMainCursor;
    pdfISI        = simResult.pdfISI;
    pdfCrosstalk  = simResult.pdfCrosstalk;
    pdfNoiseTX    = simResult.pdfNoiseTX;
    pdfNoiseRX    = simResult.pdfNoiseRX;
    pdfJitter     = simResult.pdfJitter;
    pdfTotal      = simResult.pdfTotal;

    % Determine parent figure
    if nargin < 3 || isempty(parent)
        fig = figure('Name', 'Probability Density Functions (PDFs) at Slicer Input', ...
                     'Color', 'w', 'Position', [100 100 1400 600]);
    else
        fig = parent;   % assume this is a figure or uipanel
    end

    % Subplots (a)–(f)
    pdfList = {pdfMainCursor, pdfISI, pdfCrosstalk, pdfNoiseTX, pdfNoiseRX};
    titles  = {'Main Cursor', 'Residual ISI', 'Crosstalk', 'TX Noise', 'RX Noise'};
    labels  = {'(a)', '(b)', '(c)', '(d)', '(e)'};

    subplotIdx = [1 2 3 5 6];  % MATLAB subplot positions (2 rows × 4 columns)
    
    ax = gobjects(1,5);
    for i = 1:5
        ax(i) = subplot(2, 4, subplotIdx(i), 'Parent', fig);  % create axes in fig
        plot(ax(i), pdfList{i}, amplitude, 'LineWidth', 1.5);
        ylabel(ax(i), 'Amplitude (mV)');
        title(ax(i), sprintf('%s %s', labels{i}, titles{i}));
        xlim(ax(i), [0, max(pdfList{i}) * 1.2]);

        if i ~= 1
            ylim(ax(i), [min(amplitude)*0.05, max(amplitude)*0.05]);
        else
            ylim(ax(i), [min(amplitude)*0.15, max(amplitude)*0.15]);
        end

        set(ax(i), 'FontSize', 10, 'LineWidth', 1, 'YDir', 'normal', ...
                   'XColor', [1 1 1], 'GridColor', [0 0 0]);
        grid(ax(i), 'on');
    end

    % Subplot (f) Jitter — position (7)
    axJ = subplot(2, 4, 7, 'Parent', fig);
    hold(axJ, 'on');
    numLevels = numel(pdfJitter);
    colors = lines(numLevels);

    for k = 1:numLevels
        plot(axJ, pdfJitter{k}, amplitude, 'Color', colors(k,:), 'LineWidth', 1.5);
    end

    % Jitter legend
    switch numLevels
        case 1, jitterLabels = {'Outer Levels'};
        case 2, jitterLabels = {'Outer Levels', 'Inner Levels'};
        case 3, jitterLabels = {'Outer', 'Mid', 'Inner'};
        case 4, jitterLabels = {'Outer', 'Mid-1', 'Mid-2', 'Inner'};
        otherwise
            jitterLabels = arrayfun(@(i) sprintf('Level %d', i), 1:numLevels, 'UniformOutput', false);
    end
    legend(axJ, jitterLabels, 'FontSize', 9, 'Location', 'southwest', 'Interpreter', 'latex');

    ylabel(axJ, 'Amplitude (mV)', 'Interpreter', 'latex');
    title(axJ, '(f) Jitter Noise', 'Interpreter', 'latex');
    xlim(axJ, [0, max(cellfun(@max, pdfJitter)) * 1.2]);
    ylim(axJ, [min(amplitude)*0.05, max(amplitude)*0.05]);
    set(axJ, 'FontSize', 10, 'LineWidth', 1, 'YDir', 'normal', ...
             'XColor', [1 1 1], 'GridColor', [0 0 0]);
    grid(axJ, 'on');
    hold(axJ, 'off');

    % Subplot (g) Total Signal — spanning two rows in column 4
    axTot = subplot(2, 4, [4 8], 'Parent', fig);
    plot(axTot, pdfTotal, amplitude, 'r', 'LineWidth', 2);
    ylabel(axTot, 'Amplitude (mV)', 'Interpreter', 'latex');
    title(axTot, '(g) Total Signal', 'Interpreter', 'latex');
    xlim(axTot, [0, max(pdfTotal) * 1.2]);
    ylim(axTot, [min(amplitude)*0.15, max(amplitude)*0.15]);
    set(axTot, 'FontSize', 10, 'LineWidth', 1, 'YDir', 'normal', ...
               'XColor', [1 1 1], 'GridColor', [0 0 0]);
    grid(axTot, 'on');

    % Global title
    sgtitle(fig, 'Probability Density Functions (PDFs) at Slicer Input', ...
        'FontSize', 13, 'FontWeight', 'bold', 'Interpreter', 'latex');
end
