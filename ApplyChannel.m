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

function simResult = ApplyChannel(simResult, simSettings, simResources)
% Applies channel filtering using precomputed rational models stored in simResources.
% INPUT:
%   simResult           - Struct containing output signal
%   simSettings         - Struct with simulation settings (ts, zs, zl, z0, numSamples)
%   simResources        - Struct with pre-fitted rational S-parameter models
%
% OUTPUT:
%   simResult.Yf        - Output Signal in Frequency Domain
%   simResult.output    - Output Signal in Time Domain

    % Backup current output
    simResult.outputPrevious = simResult.output;

    Yf = simResult.Yf;
    zs = simSettings.zs;
    zl = simSettings.zl;
    numSamples = simSettings.numSamples;
    fpos = simResult.fpos;

    % Retrieve rational S-parameter models
    rS11 = simResources.channel.rS11;
    rS12 = simResources.channel.rS12;
    rS21 = simResources.channel.rS21;
    rS22 = simResources.channel.rS22;

    % Evaluate frequency response
    S11 = squeeze(freqresp(rS11, fpos));
    S12 = squeeze(freqresp(rS12, fpos));
    S21 = squeeze(freqresp(rS21, fpos));
    S22 = squeeze(freqresp(rS22, fpos));

    % Compute reflection coefficients
    z0 = 2 * simSettings.z0;
    Gamma1 = (2 * zs - z0) / (2 * zs + z0);
    Gamma2 = (2 * zl - z0) / (2 * zl + z0);

    % Compute H_ch
    DeltaS = S11 .* S22 - S12 .* S21;
    numerator = S21 .* (1 - Gamma1) .* (1 + Gamma2);
    denominator = 1 - S11 .* Gamma1 - S22 .* Gamma2 + Gamma1 * Gamma2 * DeltaS;
    Hpos = numerator ./ denominator;
    
    % Build full Hermitian spectrum H[0…N-1]
    H_ch = zeros(numSamples,1);
    H_ch(1:numel(Hpos)) = Hpos;                     % 0…Nyq
    if mod(numSamples,2)==0
        tail = conj(Hpos(2:end-1));                 % even-N: drop DC & Nyq in mirror
    else
        tail = conj(Hpos(2:end));                   % odd-N: drop DC only
    end
    H_ch(numel(Hpos)+1:end) = flipud(tail);
    
    simResult.H_ch = H_ch;

    % Apply channel to input signal
    Yf = H_ch(:) .* Yf;
    simResult.Yf = Yf;
    simResult.output = ifft(Yf, 'symmetric');
end

% function simResult = ApplyChannel(simResult, simSettings, simResources)
% % GPU-accelerated ApplyChannel
% % Applies channel filtering using rational models and GPU-based FFT
% 
%     input = simResult.input;     % Already assumed to be on GPU (gpuArray)
%     ts = simSettings.ts;
%     zs = simSettings.zs;
%     zl = simSettings.zl;
%     numSamples = simSettings.numSamples;
% 
%     % Generate FFT frequency vector on GPU
%     fftFreqs = gpuArray((0:numSamples-1)') / (ts * numSamples);
% 
%     % Retrieve rational S-parameter models
%     rS11 = simResources.channel.rS11;
%     rS12 = simResources.channel.rS12;
%     rS21 = simResources.channel.rS21;
%     rS22 = simResources.channel.rS22;
% 
%     % Evaluate frequency response (still CPU-side since freqresp doesn't support gpuArray)
%     % But this is fast compared to FFT
%     S11 = gpuArray(squeeze(freqresp(rS11, fftFreqs)));
%     S12 = gpuArray(squeeze(freqresp(rS12, fftFreqs)));
%     S21 = gpuArray(squeeze(freqresp(rS21, fftFreqs)));
%     S22 = gpuArray(squeeze(freqresp(rS22, fftFreqs)));
% 
%     % Compute reflection coefficients
%     z0 = 2 * simSettings.z0;
%     Gamma1 = (2 * zs - z0) / (2 * zs + z0);
%     Gamma2 = (2 * zl - z0) / (2 * zl + z0);
% 
%     % Compute H(f)
%     DeltaS = S11 .* S22 - S12 .* S21;
%     numerator = S21 .* (1 - Gamma1) .* (1 + Gamma2);
%     denominator = 1 - S11 .* Gamma1 - S22 .* Gamma2 + Gamma1 * Gamma2 * DeltaS;
%     Hf = numerator ./ denominator;
% 
%     % Backup current output
%     simResult.outputPrevious = input;
% 
%     % Apply channel to input signal in frequency domain on GPU
%     Xf = fft(input(:), numSamples);
%     Yf = Hf(:) .* Xf;
%     simResult.output = real(ifft(Yf));
% end