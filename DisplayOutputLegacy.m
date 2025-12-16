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

function DisplayOutputLegacy(simResult, simSettings, plotTitle)
% Displays a combined plot of the output signal and cursor values.
%
% INPUTS:
%   simResult.output              - Channel response signal
%   simResult.outputTime          - Time vector corresponding to the output
%   simResult.cursorValues        - Array containing the corresponding tap amplitudes
%   simResult.cursorTimes         - Array containing the extracted cursor times (in ns)
%   plotPre                       - Number of precursor cursors to plot
%   plotPost                      - Number of postcursor cursors to plot
%   plotTitle                     - Title of the figure
    
    output = simResult.output;
    outputTime = simResult.outputTime;
    cursorValues = simResult.cursorValues;
    cursorTimes = simResult.cursorTimes;
    plotPre = simSettings.plotPre;
    plotPost = simSettings.plotPost;
    
    % Stem plot for cursor values
    figure;
    plot(outputTime * 1e9, output, 'LineWidth', 2);
    hold on;
    
    % Plot Stem Data
    stem(cursorTimes, cursorValues, 'filled', 'LineWidth', 2);

    % Plot details
    title(plotTitle);
    xlabel('Time (ns)');
    ylabel('Amplitude');
    grid on;

    % Annotate Key Points
    [mainVal, mainIdx]= max(cursorValues);
    % Highlight Main Cursor
    stem(cursorTimes(mainIdx), mainVal, 'filled', 'LineWidth', 2, 'Color', 'k'); 
    text(cursorTimes(mainIdx), mainVal, ' h_0', 'VerticalAlignment', 'bottom');

    % Annotate Precursors
    for i = 1:plotPre
        text(cursorTimes(mainIdx-i), cursorValues(mainIdx-i), [' h_{-', num2str(i),'}'], 'VerticalAlignment', 'bottom');
    end

    % Annotate Postcursors
    for i = 1:plotPost
        text(cursorTimes(mainIdx+i), cursorValues(mainIdx+i), [' h_{', num2str(i),'}'], 'VerticalAlignment', 'bottom');
    end
    
    axis([cursorTimes(mainIdx-plotPre), cursorTimes(mainIdx+plotPost), -mainVal*0.5, mainVal*1.3]);
    hold off;
end
