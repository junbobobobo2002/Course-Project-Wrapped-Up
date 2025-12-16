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

function erl_db = EvalERL(simResult, simSettings, simResources)
% EvalERL — simplified ERL from PTDR (no time gating / loss weighting)
%
% Required:
%   simResult.fftFreqs     [N x 1] double (Hz, one-sided 0 … Fs-Δf)
%   simResources.channel.rS11   (LTI/FRD/rational model)
%
% Uses (with defaults if missing):
%   simSettings.dataRate   -> fb
%   simSettings.pam        -> pam
%   simSettings.numSamples -> numSamples
%   simSettings.samplesPerSymb -> sps
%   simResult.rxBW         -> simple RX BW filter
%   simSettings.Tt         -> TX transition (optional; 0 => flat)
%   simSettings.targetSER  -> DER0
%
% Output:
%   erl_db  scalar ERL in dB

    % Load Parameters
    fftFreqs = simResult.fftFreqs(:);
    rS11  = simResources.channel.rS11;

    pam        = simSettings.pam;
    numSamples = simSettings.numSamples;
    sps        = simSettings.sps;
    DER0       = simSettings.targetSER;
    
    % Evaluate S11 on sim frequency grid
    S11_f = squeeze(freqresp(rS11, fftFreqs));
    
    % Driver and Receiver Bandwidth filters
    Ht = simResult.H_df;
    Hr = simResult.H_bw;
    
    % Unity 1-UI pulse spectrum X(f) (Annex uses sinc(x)=sin(x)/x, x=f*Tb)
    input_symbols = zeros(ceil(numSamples / sps), 1);
    input_symbols(10) = 1;
    input = kron(input_symbols, ones(sps, 1));
    Xf = fft(input, numSamples);
    
    % Filtered reflection spectrum and PTDR(t)
    Hii_f = Ht .* S11_f .* Hr;     % filtered S11
    ptdr_f = Xf .* Hii_f;          % frequency-domain PTDR
    
    ptdr = real(ifft(ptdr_f,'symmetric'));                 % time-domain PTDR (unity pulse)
    
    % Pick the phase that yields the maximum variance
    sigma_max = -inf;
    for m = 0:(sps-1)
        h = ptdr(m+1:sps:end);                  % UI-spaced samples at phase m
        sigma = sqrt(sum(h.^2) * (1/3) * (pam+1)/(pam-1));
        if sigma > sigma_max
            sigma_max = sigma;
        end
    end
    
    % ---------- Gaussian quantile via norminv ----------
    % Amplitude level exceeded with probability DER0 for N(0, sigma_max^2)
    A_q = abs(norminv(1 - DER0, 0, sigma_max));
    A_q = max(A_q, realmin);                    % guard against log of 0
    
    % ---------- ERL ----------
    erl_db = -20*log10(A_q);
end