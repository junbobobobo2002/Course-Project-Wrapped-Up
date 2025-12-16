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

function DisplayFreqResponse(simSettings, ax)
%   Plots frequency responses of the channel and crosstalk files
%
%   Inputs:
%       simSettings.channelFilename         - Main channel S-parameter file (.s4p)
%       simSettings.crosstalk_filenames     - Cell array of crosstalk S-parameter files (.s4p)
%       simSettings.zl                      - Load impedance in ohms
%       simSettings.zs                      - Source impedance in ohms
    
    channelFilename = simSettings.channelFilename;
    crosstalkFilenames = simSettings.crosstalkFilenames;
    zl = simSettings.zl;
    zs = simSettings.zs;
    
    if nargin < 2 || isempty(ax)
        figure;             % fallback to standalone behavior
        ax = gca;
    end
    hold(ax, 'on');

    % Plot main channel response
    % PlotFreqResponse(ax, channelFilename, zs, zl, 'Main Channel', true);
    PlotFreqResponse(ax, channelFilename, zs, zl, channelFilename, true);
    

    % Plot crosstalk responses
    for i = 1:length(crosstalkFilenames)
        % PlotFreqResponse(ax, crosstalkFilenames{i}, zs, zl, ['Crosstalk ', num2str(i)], false);
        PlotFreqResponse(ax, crosstalkFilenames{i}, zs, zl, crosstalkFilenames{i}, false);
    end

    xlabel(ax, 'Frequency (Hz)', 'Interpreter', 'latex');
    ylabel(ax, 'Magnitude', 'Interpreter', 'latex');
    title(ax, 'Frequency Responses of Channel and Crosstalk', 'Interpreter', 'latex');
    legend(ax, 'Interpreter', 'none');
    legend(ax, 'show');
    grid(ax, 'on');
    hold(ax, 'off');
end

function PlotFreqResponse(ax, filename, zs, zl, label, isThru)
    sp = sparameters(filename);
    data = sp.Parameters;
    freq = sp.Frequencies;
    z0 = sp.Impedance;

    diffdata = s2sdd(data);
    diffz0 = 2 * z0;

    difftransfunc = s2tf(diffdata, diffz0, zs * 2, zl * 2);
    
    if isThru, linewidth = 2.0; else linewidth = 1.0; end

    plot(ax, freq*1.e-9,20*log10(abs(difftransfunc)),'DisplayName', label, 'LineWidth', linewidth);
    xlim(ax, [0, max(freq)*1.e-9]);
end