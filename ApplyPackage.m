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

function simResult = ApplyPackage(simResult, simSettings)
% Applies package effect to the input pulse.
% INPUT:
%   simResult           - Struct containing input signal, fft frequencies
%   simSettings         - Struct with simulation settings
%
% OUTPUT:
%   simResult.input     - Filtered signal in time domain

    Yf = simResult.Yf;
    fftFreqs = simResult.fftFreqs(:);
    Cd = simSettings.Cd;
    Ls = simSettings.Ls;
    Cb = simSettings.Cb;

    s = 1j*2*pi*fftFreqs;
    
    % Tranmitter package transfer function
    H_tx_package = (1+1./(s*Cb)) ./ ((1+s*Ls)+(1+1./(s*Cb)));
    H_tx_package(1) = 1;

    % Receiver package transfer function
    H_rx_package = (1+1./(s*Cd)) ./ ((1+s*Ls)+(1+1./(s*Cd)));
    H_rx_package(1) = 1;
    
    Yf = Yf .* H_tx_package .* H_rx_package;
    simResult.H_tx_package = H_tx_package;
    simResult.H_rx_package = H_rx_package;
    simResult.Yf = Yf;
    simResult.output = real(ifft(Yf));
end