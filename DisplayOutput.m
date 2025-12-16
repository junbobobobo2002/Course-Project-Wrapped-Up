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

function DisplayOutput(simResult, simSettings, plotTitle, ax)
% Displays a stylized plot of the output signal and cursor taps.
%
% INPUTS:
%   simResult.output           - Channel response signal
%   simResult.outputTime       - Time vector (in seconds)
%   simResult.cursorValues     - Tap amplitudes (in volts)
%   simResult.cursorTimes      - Tap locations (in seconds)
%   simSettings.ts             - Sampling interval (in seconds)
%   simSettings.sps            - Samples per symbol (UI)
%   simSettings.plotPre        - Number of precursors to label
%   simSettings.plotPost       - Number of postcursors to label
%   plotTitle                  - Title of the figure
%   ax                         - Plot axes

    % Extract and scale data
    output = simResult.output;
    ts = simSettings.ts;
    sps = simSettings.sps;

    outputTime = simResult.outputTime / (ts * sps);              % Time in UI
    cursorTimes = simResult.cursorTimes * 1e-9 / (ts * sps);     % Time in UI
    cursorValues = simResult.cursorValues * 1e3;                            % Amplitude in mV

    plotPre = simSettings.plotPre;
    plotPost = simSettings.plotPost;

    % Plot signal
    if nargin < 4 || isempty(ax)
        figure;             % fallback to standalone behavior
        ax = gca;
    end

    plot(ax, outputTime, output * 1e3, 'r', 'LineWidth', 2);  % Convert output to mV
    hold(ax, 'on');

    % Stem-like tap markers (hollow red circles)
    plot(ax, cursorTimes, cursorValues, 'ro', 'MarkerSize', 6, 'LineWidth', 1.5);

    % Find and annotate main cursor (h_0)
    [~, mainIdx] = max(cursorValues);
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

    % Axes and styling
    xlabel(ax, 'Time (UI)', 'Interpreter', 'latex');
    ylabel(ax, 'Amplitude (mV)', 'Interpreter', 'latex');
    title(ax, plotTitle, 'Interpreter', 'latex');
    grid(ax, 'on');

    % Set axis limits robustly
    leftBound = max(1, mainIdx - plotPre);
    rightBound = min(length(cursorTimes), mainIdx + plotPost);
    xlim(ax, [cursorTimes(leftBound) - 1, cursorTimes(rightBound) + 1]);

    ylim(ax, [-0.3 * max(abs(cursorValues)), 1.2 * max(cursorValues)]);

    hold(ax, 'off');
end
