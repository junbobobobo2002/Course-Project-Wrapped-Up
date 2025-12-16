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

function simResult = ApplyDriverFilter(simResult, simSettings)
% Applies the (Gaussian) driver filter to the input pulse.
% INPUT:
%   simResult           - Struct containing input signal in frequency domain, fft frequencies
%   simSettings         - Struct with simulation settings (dataRate, numSamples, Tt)
%
% OUTPUT:
%   simResult.output     - Filtered signal in time domain

    Yf = simResult.Yf;
    fftFreqs = simResult.fftFreqs;
    Tt = simSettings.Tt;
    dataRate = simSettings.dataRate;
    
    a = 0.8 / (Tt / dataRate);      % a = 0.8 / Tt (20%-80% rise/fall time in second)
    H_df = exp(-(pi * fftFreqs / a).^2);
    
    Yf = Yf .* H_df(:);
    
    simResult.H_df = H_df;
    simResult.Yf = Yf;
    simResult.output = real(ifft(Yf));
end