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

function [icn_vrms, icn_db_vs] = EvalICN(simResult, simSettings, simResources)
% EvalICN_abs — Absolute ICN per PAM-M sinc^2-weighted integral (Vrms)
% ICN = Vs * sqrt( (1/3*(M + 1)/(M - 1)) * (1/(2 fN)) * ∫ Σ_i |Hx,i(f)|^2 * sinc^2(f/(2 fN)) df )

    % Unpack params
    f_all = simResult.fftFreqs(:);                 % can be double-sided or one-sided
    M     = simSettings.pam;
    fN    = simSettings.dataRate/2;                % Nyquist frequency (Hz)
    z0 = simSettings.z0;  zs = simSettings.zs;  zl = simSettings.zl;

    % Peak-to-peak +/-Vs
    Vs = 2;

    % Diff terminations
    Gamma1 = (2*zs - 2*z0) / (2*zs + 2*z0);
    Gamma2 = (2*zl - 2*z0) / (2*zl + 2*z0);

    % Detect grid type & build positive-freq set
    has_neg = any(f_all < 0);
    if has_neg
        pos_mask   = (f_all > 0);                 % use all positive f (your grid likely spans up to Fs/2)
        sym_factor = 2;                           % |.|^2 even → double positive half
    else
        pos_mask   = (f_all >= 0);
        sym_factor = 1;
    end
    fI = f_all(pos_mask);
    if isempty(fI), error('EvalICN_abs: empty positive-frequency set.'); end

    % Helper: Γ-terminated forward transfer H21 at given freqs
    function H = h21_term(rS11,rS12,rS21,rS22, ff)
        S11 = squeeze(freqresp(rS11, ff));
        S12 = squeeze(freqresp(rS12, ff));
        S21 = squeeze(freqresp(rS21, ff));
        S22 = squeeze(freqresp(rS22, ff));
        DeltaS = S11.*S22 - S12.*S21;
        numer  = S21 .* (1 - Gamma1) .* (1 + Gamma2);
        denom  = 1 - S11.*Gamma1 - S22.*Gamma2 + Gamma1.*Gamma2.*DeltaS;
        H = numer ./ denom;
    end

    % Optional RX front-end chain to place ICN at slicer (if fields exist)
    Hfe = ones(size(fI));
    chain_fields = {'H_df','H_tx_package','H_rx_package','H_bw','H_ctle','H_vga'};
    for c = 1:numel(chain_fields)
        fld = chain_fields{c};
        if isfield(simResult, fld) && ~isempty(simResult.(fld))
            Hfull = simResult.(fld)(:);
            if numel(Hfull) == numel(f_all)
                Hfe = Hfe .* Hfull(pos_mask);
            end
        end
    end

    % Sum aggressors’ |H_x,i(f)|^2 (including front-end if provided)
    K = numel(simResources.crosstalk);
    sum_xt_pow = zeros(size(fI));
    for k = 1:K
        xt = simResources.crosstalk(k);
        Hxk = h21_term(xt.rS11,xt.rS12,xt.rS21,xt.rS22, fI) .* Hfe;
        sum_xt_pow = sum_xt_pow + abs(Hxk).^2;
    end

    % PAM-M baseband shaping: sinc^2(f/(2 fN)), using MATLAB's sinc
    Ws = sinc(fI/(2*fN)).^2;

    % Continuous-time normalization 1/(2 fN) and double-sided symmetry
    integrand   = sum_xt_pow .* Ws;               % |Hx|^2 * sinc^2
    num_integral = sym_factor * trapz(fI, integrand);
    norm_ct      = 1 / (2*fN);

    % PAM-M variance factor
    alpha = (1/3 * (M + 1) / (M - 1));

    % ICN in volts RMS
    icn_vrms = Vs * sqrt(alpha * norm_ct * num_integral);

    % Optional: ICN in dB relative to Vs (per-level step)
    icn_db_vs = 20*log10(max(icn_vrms, 1e-30) / max(Vs,1e-30));
end
