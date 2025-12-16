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

%% Convert 4-Port Single-Ended S-Parameters to 2-Port Differential S-Parameters
%
% -------------------------------------------------------------------------
% 1. PORT PAIRING FOR THIS FIXTURE
% -------------------------------------------------------------------------
% The original .s4p file contains the following header:
%
%   !! PORT DEFINITIONS:
%   !! Port 1 -----> TX Side G11     RX Side <----- Port 2
%   !! Port 3 -----> TX Side G12     RX Side <----- Port 4
%
% This means the true differential pairs are:
%
%   Differential Port 1 (TX):   Ports (1, 3)
%   Differential Port 2 (RX):   Ports (2, 4)
%
% MATLAB's s2sdd() **default option (option = 1)** uses the same pairing,
% so `s2sdd(s4p.Parameters)` automatically applies the correct mode
% conversion for this file.
%
% -------------------------------------------------------------------------
% 2. REFERENCE IMPEDANCE: 50 Ω (SE) → 100 Ω (DIFF)
% -------------------------------------------------------------------------
% The original S4P file is referenced to 50 Ω *per single-ended port*.
% A differential port consists of two 50-Ω single-ended conductors, so the
% matched differential impedance is:
%
%       Zdiff = Zse + Zse = 50 Ω + 50 Ω = 100 Ω
%
% When constructing the differential S2P file, we therefore set the
% reference impedance to 2*z0 = 100 Ω.

% Specify the S4P file name
input_file = 'DPO_10in_Meg7_THRU.s4p';

% Extract base name and create output .s2p filename
[folder, base, ~] = fileparts(input_file);
output_file = fullfile(folder, [base, '.s2p']);

% Load the 4-port single-ended S-parameter file
s4p = sparameters(input_file);

% Convert to 2-port
diffdata = s2sdd(s4p.Parameters);
freq = s4p.Frequencies;
z0 = s4p.Impedance;
s2p = sparameters(diffdata, freq, 2*z0);

% Write the output file
rfwrite(s2p, output_file);
fprintf('Converted "%s"  -->  "%s"\n', input_file, output_file);
