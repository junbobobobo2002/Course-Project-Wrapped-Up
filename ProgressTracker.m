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

classdef ProgressTracker < handle
    properties
        Count = 0;
        Total = 1;
        StartTime
    end

    methods
        function obj = ProgressTracker(total)
            obj.Total = total;
            obj.StartTime = tic;
        end

        function update(obj)
            obj.Count = obj.Count + 1;
            if mod(obj.Count, max(1, floor(obj.Total / 1000))) == 0 || obj.Count == obj.Total
                elapsed = toc(obj.StartTime);
                remaining = (elapsed / obj.Count) * (obj.Total - obj.Count);
                fprintf('Progress: %5.1f%% (%d / %d), Elapsed: %.1fs, Remaining: %.1fs\n', ...
                        100 * obj.Count / obj.Total, obj.Count, obj.Total, elapsed, remaining);
            end
        end
    end
end
