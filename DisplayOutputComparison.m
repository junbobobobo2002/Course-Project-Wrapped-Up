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

function DisplayOutputComparison(simResult, simSettings, plotTitle, label1, label2, ax)
% Plots the channel output and a previous signal (e.g., FFE output) in a
% stylized format similar to published figures.
%
% INPUTS:
%   simResult.output             - Current signal
%   simResult.outputPrevious     - Previous signal
%   simResult.outputTime         - Time vector (in seconds)
%   simResult.cursorValues       - Tap amplitudes (in volts)
%   simResult.cursorTimes        - Tap locations (in seconds)
%   simSettings.ts               - Sampling interval (in seconds)
%   simSettings.sps              - Samples per symbol (UI)
%   simSettings.plotPre          - Number of precursors to label
%   simSettings.plotPost         - Number of postcursors to label
%   plotTitle                    - Title of the figure
%   label1                       - Label 1 of legend (previous signal)
%   label2                       - Label 2 of legend (current signal)

    % Convert units
    ts = simSettings.ts;
    sps = simSettings.sps;

    timeUI = simResult.outputTime / (ts * sps);
    outputRed = simResult.output * 1e3;                 % Current signal (mV)
    outputBlack = simResult.outputPrevious * 1e3;       % Previous signal (mV)

    cursorTimes = simResult.cursorTimes * 1e-9 / (ts * sps); % Tap locations in UI
    cursorValues = simResult.cursorValues * 1e3;             % Tap amplitudes in mV

    plotPre = simSettings.plotPre;
    plotPost = simSettings.plotPost;

    % Main cursor index
    [~, mainIdx] = max(cursorValues);

    % Start plotting
    if nargin < 6 || isempty(ax)
        figure;             % fallback to standalone behavior
        ax = gca;
    end

    % Plot previous signal (black line)
    plot(ax, timeUI, outputBlack, 'k', 'LineWidth', 2); 
    hold(ax, 'on');

    % Plot current signal (red line)
    plot(ax, timeUI, outputRed, 'r', 'LineWidth', 2); 

    % Hollow red circles for cursor values
    plot(ax, cursorTimes, cursorValues, 'ro', 'MarkerSize', 6, 'LineWidth', 1.5);

    % Highlight main cursor with filled black circle
    % plot(ax, cursorTimes(mainIdx), cursorValues(mainIdx), 'ko', 'MarkerSize', 8, 'LineWidth', 2);

    % Annotate h_0
    text(ax, cursorTimes(mainIdx), cursorValues(mainIdx), '$h_0$', ...
        'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'left', 'Interpreter', 'latex');

    % Annotate precursors
    for i = 1:plotPre
        idx = mainIdx - i;
        if idx >= 1
            text(ax, cursorTimes(idx), cursorValues(idx), ...
                ['$h_{-', num2str(i), '}$'], ...
                'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'left', 'Interpreter', 'latex');
        end
    end

    % Annotate postcursors
    for i = 1:plotPost
        idx = mainIdx + i;
        if idx <= length(cursorValues)
            text(ax, cursorTimes(idx), cursorValues(idx), ...
                ['$h_{', num2str(i), '}$'], ...
                'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'left', 'Interpreter', 'latex');
        end
    end

    % Labels, grid, and axis formatting
    xlabel(ax, 'Time (UI)', 'Interpreter', 'latex');
    ylabel(ax, 'Amplitude (mV)', 'Interpreter', 'latex');
    title(ax, plotTitle, 'Interpreter', 'latex');
    legend(ax, label1, label2, 'Location', 'best', 'Interpreter', 'latex');
    grid(ax, 'on');

    % Set axis bounds
    leftBound = max(1, mainIdx - plotPre);
    rightBound = min(length(cursorTimes), mainIdx + plotPost);
    yBound = max([max(outputBlack), max(abs(cursorValues))]);
    xlim(ax, [cursorTimes(leftBound) - 1, cursorTimes(rightBound) + 1]);
    ylim(ax, [-0.3 * yBound, 1.2 * yBound]);

    hold(ax, 'off');
end