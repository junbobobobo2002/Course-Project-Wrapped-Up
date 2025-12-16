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


%% Batch script for running RunFullPruned on multiple channels
% ------------------------------------------------------------
% This script allows easy selection of the victim channel and its
% corresponding crosstalk aggressors for batch execution.
% ------------------------------------------------------------

clearvars;
% close all;
t_start = tic;
PrintGPLNotice();

CASES = {
    'DPO_10in_Meg7_THRU.s4p', { ...
        'DPO_10in_Meg7_NENF1415.s4p', ...
        'DPO_10in_Meg7_NENF1112.s4p', ...
        'DPO_10in_Meg7_NENF89.s4p', ...
        'DPO_10in_Meg7_FENH1415.s4p', ...
        'DPO_10in_Meg7_FENH1112.s4p', ...
        'DPO_10in_Meg7_FENH89.s4p', ...
        'DPO_10in_Meg7_FENG1415.s4p', ...
        'DPO_10in_Meg7_FENG89.s4p' ...
    };
    
    % 'DPO_14in_Meg7_THRU.s4p', { ...
    %     'DPO_14in_Meg7_NENF1415.s4p', ...
    %     'DPO_14in_Meg7_NENF1112.s4p', ...
    %     'DPO_14in_Meg7_NENF89.s4p', ...
    %     'DPO_14in_Meg7_FENH1415.s4p', ...
    %     'DPO_14in_Meg7_FENH1112.s4p', ...
    %     'DPO_14in_Meg7_FENH89.s4p', ...
    %     'DPO_14in_Meg7_FENG1415.s4p', ...
    %     'DPO_14in_Meg7_FENG89.s4p' ...
    % };
    
    % 'DPO_12in_Meg7_THRU.s4p', { ...
    %     'DPO_12in_Meg7_NENF1415.s4p', ...
    %     'DPO_12in_Meg7_NENF1112.s4p', ...
    %     'DPO_12in_Meg7_NENF89.s4p', ...
    %     'DPO_12in_Meg7_FENH1415.s4p', ...
    %     'DPO_12in_Meg7_FENH1112.s4p', ...
    %     'DPO_12in_Meg7_FENH89.s4p', ...
    %     'DPO_12in_Meg7_FENG1415.s4p', ...
    %     'DPO_12in_Meg7_FENG89.s4p' ...
    % };
    % 
    % 'C2M__Z100_IL14_WC_BOR_H_L_H_THRU.s4p', { ...
    %     'C2M__Z100_IL14_WC_BOR_H_L_H_FEXT1.s4p', ...
    %     'C2M__Z100_IL14_WC_BOR_H_L_H_FEXT2.s4p', ...
    %     'C2M__Z100_IL14_WC_BOR_H_L_H_FEXT3.s4p', ...
    %     'C2M__Z100_IL14_WC_BOR_H_L_H_NEXT1.s4p', ...
    %     'C2M__Z100_IL14_WC_BOR_H_L_H_NEXT2.s4p', ...
    %     'C2M__Z100_IL14_WC_BOR_H_L_H_NEXT3.s4p', ...
    %     'C2M__Z100_IL14_WC_BOR_H_L_H_NEXT4.s4p' ...
    % };
    % 
    % 'TEC_Whisper27in_THRU_G14G15_07202016.s4p', { ...
    %     'TEC_Whisper27in_FEXT_F11F12_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_FEXT_F14F15_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_FEXT_F17F18_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_FEXT_G11G12_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_FEXT_G17G18_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_FEXT_H11H12_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_FEXT_H14H15_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_FEXT_H17H18_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_F11F12_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_F14F15_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_F17F18_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_G11G12_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_G17G18_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_H11H12_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_H14H15_to_G14G15_07212016.s4p', ...
    %     'TEC_Whisper27in_NEXT_H17H18_to_G14G15_07212016.s4p' ...
    % };
};

%% ==== Configure Simulation Settings ====
    simSettings = struct();

    % Package parameters
    simSettings.Cd = 100e-15;                            % Die-side capacitance (F) in π ladder model
    simSettings.Ls = 120e-12;                            % Series inductance (H) in π ladder model
    simSettings.Cb = 30e-15;                             % Bump-side capacitance (F) in π ladder model
    % simSettings.Cd = 10e-15;
    % simSettings.Ls = 10e-12;
    % simSettings.Cb = 3e-15;
    
    % Define number of pre-cursors and post-cursors to track
    simSettings.trackPre = 50;                           % Number of pre-cursors to track
    simSettings.trackPost = 100;                         % Number of post-cursors to track
    
    % Link settings
    simSettings.dataRate = 56 * 1e9;                     % Data rate
    simSettings.pam = 4;                                 % PAM levels (e.g. 2, 4, 6, 8)
    simSettings.targetSER = 1e-5;                        % Target SER
    simSettings.sps = 64;                                % Samples per symbol
    simSettings.numSamples = 2^14;                       % Number of samples to simulate
    simSettings.Tt = 0.4;                                % 20% - 80% rise/fall time in UI (e.g., 0.4)
    simSettings.txSNDR = 33;                             % In-band (Nyquist) TX SNDR in dB at 112 Gsym/s
    simSettings.rxPSD = 8e-9 * 1e-9;                     % RX PSD (V^2/Hz)
    
    % Optimization (digital equalizers) settings
    simSettings.numTXFFE = 5;                            % Number of precursor taps + 1 (main cursor)
    simSettings.numRXFFE = 15;                           % Number of RX FFE taps
    simSettings.numRXDFE = 1;                            % Number of RX DFE taps
    
    % ---- Define parameters to sweep ----
    % TX and RX termination resistance (Ohm)
    % simSettings.txRes = [30 35 40 45 50];
    % simSettings.rxRes = [50 55 60 65 70];
    simSettings.txRes = 50;
    simSettings.rxRes = 50;
    
    % CTLE pole frequencies (Hz)
    % fp1 = (20e9 : 500e7 : 30e9);
    % fp2 = (500e6 : 100e6 : 900e6);
    % fp3 = (50e9 : 1e9 : 56e9);
    simSettings.fp1 = (20e9 : 1e9 : 30e9);
    simSettings.fp2 = (500e6 : 50e6 : 900e6);
    simSettings.fp3 = (50e9 : 1e9 : 56e9);
    
    % CTLE DC gains (dB)
    simSettings.g1 = (-20 : 5 : 0);
    simSettings.g2 = (-8 : 2 : 0);
    
    % RX front-end bandwidth limitation (Hz)
    simSettings.rxBW = (25e9 : 1000e6 : 31e9);
    % simSettings.rxBW = (25e9 : 2e9 : 31e9);
    
    % VGA gain (dB) and bandwidth (Hz)
    simSettings.vgaGain = (0 : 1 : 20);
    simSettings.vgaBW   = 1e12;
    
    % ---- Quick test set ----
    % simSettings.g1   = -10;
    % simSettings.g2   = -4;
    % simSettings.fp1  = 26e9;
    % simSettings.fp2  = 750e6;
    % simSettings.fp3  = 54e9;
    % simSettings.rxBW = 25e9;
    % simSettings.vgaGain = 10;

    simSettings.ts = 1 / simSettings.dataRate / simSettings.sps;

    % ---- Performance Assessment Settings ----
    simSettings.plotPre         = 5;
    simSettings.plotPost        = 12;
    simSettings.numPlotPoints   = 10000;
    simSettings.jitterSampling  = 0.01;
    simSettings.diracSeparation = 0.02;

    %% ==== Configure Prune Settings ====
    pruneSettings = struct();
    
    % ---- Pruning Config ----
    pruneSettings.coarse_samples   = 2^8;      % number of random samples per anchor
    pruneSettings.lambda_ridge     = 1e-6;     % ridge strength
    pruneSettings.ub_sigma_factor  = 0.5;      % 2.0 conservative | 1.0 moderate | 0.5 aggressive
    pruneSettings.region_min_evals = 2^8;      % small regions: evaluate a few reps directly
    pruneSettings.max_refine_nodes = 2^8;      % safety cap per worker (prevents runaway)
    
    % ---- Population/batch scheduling ----
    pruneSettings.pop_scheduling   = true;     % whether to enable population scheduling
    pruneSettings.batch_size       = 2^3;      % how many anchors to process per batch
    pruneSettings.pilot_samples    = 2^8;      % cheap initial sampling per anchor to estimate potential

%% === Run all case(s) ===
n = size(CASES,1);
fprintf('Running %d case(s)...\n', n);

% Decide grid layout (rows x cols) based on number of channels
[nRows, nCols] = choose_grid(n);

% Master figure and outer tab group
master  = figure('Name','Batch Results', 'Visible','on');
outerTG = uitabgroup(master);

% --------- Define plot names and tab titles ----------
plotFieldNames = { ...
    'freqResp', ...
    'pulse_drvOut', ...
    'pulse_chOut', ...
    'pulse_rxBWIn', ...
    'pulse_ctleCmp', ...
    'pulse_vgaOut', ...
    'pulse_txffeOut', ...
    'pulse_rxffeOut', ...
    'pulse_dfeIn' ...
};

tabTitles = { ...
    'Freq Response', ...
    'Driver Output', ...
    'Channel Output', ...
    'CTLE Input (after RX BW)', ...
    'CTLE Comparison', ...
    'VGA Output', ...
    'After TX FFE Adaptation', ...
    'After RX FFE Adaptation', ...
    'Slicer Input' ...
};

nPlotTypes = numel(plotFieldNames);

% Storage for all axes (one per plot type per channel)
axGrid = struct();
for k = 1:nPlotTypes
    fName = plotFieldNames{k};

    % Pre-allocate cell array of axes for this plot type: 1 x n channels
    axGrid.(fName) = cell(1, n);

    % Create tab and tiledlayout
    tab = uitab(outerTG, 'Title', tabTitles{k});
    tg  = tiledlayout(tab, nRows, nCols, ...
        'TileSpacing','compact', 'Padding','compact');

    % Create an axis for every channel in this tab
    for i = 1:n
        axGrid.(fName){i} = nexttile(tg);
        title(axGrid.(fName){i}, sprintf('Case %d', i), 'Interpreter','none');
    end
end

% ---- Special handling for 2D PDF: one main tab + inner tabs per case ----
tab_pdf2d = uitab(outerTG, 'Title', '2D Pdfs');
pdf2dTG      = uitabgroup(tab_pdf2d);
pdf2dParent  = cell(1, n);

for iCase = 1:n
    caseTitle = sprintf('Case %d', iCase);
    thisTab   = uitab(pdf2dTG, 'Title', caseTitle);
    pdf2dParent{iCase} = thisTab;
end

% ------------------------------------------------------------------
%  PDF3D (Panels 1–5)
%  1 = Main (tab)
%  2 = Heat Map (tab)
%  3 = SER Contour (tab)
%  4 = Horizontal Bathtub (LIKE PDF2D → use panel container)
%  5 = Vertical Bathtub (tab)
% ------------------------------------------------------------------

pdf3dTitles = { ...
    'PDF3D: Main', ...
    'PDF3D: Heat Map', ...
    'PDF3D: Target SER Contour', ...
    'PDF3D: Horizontal Bathtub', ...
    'PDF3D: Vertical Bathtub' ...
};

axPDF3D = cell(1,5);

% ---- Panels 1,2,3,5: real axes in tabs ----
for panelIdx = [1 2 3 5]
    tab = uitab(outerTG,'Title',pdf3dTitles{panelIdx});
    tg  = tiledlayout(tab, nRows, nCols,'TileSpacing','compact','Padding','compact');

    axPDF3D{panelIdx} = cell(1,n);
    for iCase = 1:n
        axPDF3D{panelIdx}{iCase} = nexttile(tg);
        title(axPDF3D{panelIdx}{iCase}, sprintf('Case %d', iCase),'Interpreter','none');
    end
end

% --- Panel 4: Horizontal Bathtub — use uipanel instead of axes ---
tabHB = uitab(outerTG, 'Title', 'PDF3D: Horizontal Bathtub');
axPDF3D{4} = cell(1,n);
tileW = 1 / nCols;
tileH = 1 / nRows;

for iCase = 1:n
    row = ceil(iCase / nCols);
    col = iCase - (row-1)*nCols;

    xpos = (col-1) * tileW;
    ypos = 1 - row * tileH;

    pnl = uipanel('Parent', tabHB, ...
                  'Units','normalized', ...
                  'Position',[xpos, ypos, tileW, tileH], ...
                  'BorderType','none');

    axPDF3D{4}{iCase} = pnl;
end

%% ==== Main loop ====
for i = 1:n
    channelFilename    = CASES{i,1};
    crosstalkFilenames = CASES{i,2};

    fprintf('\n[%d/%d] %s\n', i, n, channelFilename);

    % ---------------- Build axIn ----------------
    axIn.freqResp       = axGrid.freqResp{i};
    axIn.pulse_drvOut   = axGrid.pulse_drvOut{i};
    axIn.pulse_chOut    = axGrid.pulse_chOut{i};
    axIn.pulse_rxBWIn   = axGrid.pulse_rxBWIn{i};
    axIn.pulse_ctleCmp  = axGrid.pulse_ctleCmp{i};
    axIn.pulse_vgaOut   = axGrid.pulse_vgaOut{i};
    axIn.pulse_txffeOut = axGrid.pulse_txffeOut{i};
    axIn.pulse_rxffeOut = axGrid.pulse_rxffeOut{i};
    axIn.pulse_dfeIn    = axGrid.pulse_dfeIn{i};

    % PDF2D parent
    axIn.pdf2d = pdf2dParent{i};

    % PDF3D: 5 panels
    axIn.pdf3d = gobjects(1,5);  % not really gobjects — will insert panel for idx4
    axIn.pdf3d(1) = axPDF3D{1}{i};
    axIn.pdf3d(2) = axPDF3D{2}{i};
    axIn.pdf3d(3) = axPDF3D{3}{i};
    % Horizontal bathtub (panel 4) → UIPANEL
    axIn.pdf3d(4) = axPDF3D{4}{i};  
    axIn.pdf3d(5) = axPDF3D{5}{i};

    % Run main routine
    benchmark = false;
    plot_     = true;
    save_     = true;
    RunFullPruned(channelFilename, crosstalkFilenames, ...
                  simSettings, pruneSettings, ...
                  axIn, benchmark, plot_, save_);
end

elapsed_sec = toc(t_start);
elapsed_str = format_elapsed(elapsed_sec);
fprintf('\n=== All cases finished ===\n');
fprintf('Time Elapsed: %s\n\n', elapsed_str);

%% ==== Helper ====
function [nRows, nCols] = choose_grid(nChan)
    switch nChan
        case 1, nRows=1; nCols=1;
        case 2, nRows=1; nCols=2;
        case {3,4}, nRows=2; nCols=2;
        case {5,6}, nRows=2; nCols=3;
        otherwise
            nCols = ceil(sqrt(nChan));
            nRows = ceil(nChan/nCols);
    end
end

function s = format_elapsed(t)
    hrs = floor(t / 3600);
    mins = floor((t - hrs*3600) / 60);
    secs = round(t - hrs*3600 - mins*60);

    s = sprintf('%02d:%02d:%02d', hrs, mins, secs);
end