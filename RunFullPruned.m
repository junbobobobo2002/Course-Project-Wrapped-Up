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

%% ==== RunFullPruned to Generate Report Results ====
function [BEST, bestPerTask] = RunFullPruned(channelFilename, crosstalkFilenames, ...
                                             simSettings, pruneSettings, ...
                                             axIn, benchmark, plot_, save_)
    % Unpack the parameters
    Cd         = simSettings.Cd;
    Ls         = simSettings.Ls;
    Cb         = simSettings.Cb;
    trackPre   = simSettings.trackPre;
    trackPost  = simSettings.trackPost;
    dataRate   = simSettings.dataRate;
    pam        = simSettings.pam;
    sps        = simSettings.sps;
    numSamples = simSettings.numSamples;
    Tt         = simSettings.Tt;
    txSNDR     = simSettings.txSNDR;
    rxPSD      = simSettings.rxPSD;
    numTXFFE   = simSettings.numTXFFE;
    numRXFFE   = simSettings.numRXFFE;
    numRXDFE   = simSettings.numRXDFE;
    txRes      = simSettings.txRes;
    rxRes      = simSettings.rxRes;
    fp1        = simSettings.fp1;
    fp2        = simSettings.fp2;
    fp3        = simSettings.fp3;
    g1         = simSettings.g1;
    g2         = simSettings.g2;
    rxBW       = simSettings.rxBW;
    vgaGain    = simSettings.vgaGain;
    vgaBW      = simSettings.vgaBW;
    ts         = simSettings.ts;
    
    % Simulation resources: initialize parallel pool
    if isempty(gcp('nocreate'))
        parpool;
    end
    
    % Fit rational models for channels and crosstalk aggressors
    cacheDir = 'rational_cache';
    if ~exist(cacheDir, 'dir')
        mkdir(cacheDir);  % Create the folder if not exist
    end
    
    % Fit main channel
    baseName = matlab.lang.makeValidName(channelFilename);
    cachePath = fullfile(cacheDir, [baseName '_main.mat']);
    
    if isfile(cachePath)
        fprintf('[INFO] Loading cached rational model for main channel: %s\n', channelFilename);
        channel = load(cachePath, 'channel');
        channelModel = channel.channel;
        
        % Still need to load z0 separately
        S = sparameters(channelFilename);
        z0 = S.Impedance;
    else
        fprintf('[INFO] Fitting rational model for main channel: %s\n', channelFilename);
        S = sparameters(channelFilename);
        diffdata = s2sdd(S.Parameters);
        freq = S.Frequencies;
        z0 = S.Impedance;
    
        S_params = {
            squeeze(diffdata(1,1,:));
            squeeze(diffdata(1,2,:));
            squeeze(diffdata(2,1,:));
            squeeze(diffdata(2,2,:));
        };
    
        rS_params = cell(1,4);
        parfor k = 1:4
            rS_params{k} = rational(freq, S_params{k}, 'Tolerance', -80);
        end
    
        channel.rS11 = rS_params{1};
        channel.rS12 = rS_params{2};
        channel.rS21 = rS_params{3};
        channel.rS22 = rS_params{4};
    
        channelModel = channel;
        save(cachePath, 'channel', '-v7.3');
        fprintf('[INFO] Saved main channel model: %s\n', cachePath);
    end
    
    % ==== Fit Crosstalk Aggressors ====
    numXT = numel(crosstalkFilenames);
    filenames = crosstalkFilenames;
    xtModels = cell(1, numXT);
    xtCachePaths = cell(1, numXT);
    xtNeedFit = false(1, numXT);
    
    for i = 1:numXT
        baseName = matlab.lang.makeValidName(filenames{i});
        path = fullfile(cacheDir, [baseName '_xt.mat']);
        xtCachePaths{i} = path;
        if ~isfile(path)
            fprintf('[INFO] Crosstalk model NOT found. Will fit: %s\n', filenames{i});
            xtNeedFit(i) = true;
        else
            fprintf('[INFO] Crosstalk model cached. Will load: %s\n', filenames{i});
        end
    end
    
    % Fit only the models that are missing
    parfor i = 1:numXT
        if xtNeedFit(i)
            file = filenames{i};
            S = sparameters(file);
            diffdata = s2sdd(S.Parameters);
            freq = S.Frequencies;
    
            S_params = {
                squeeze(diffdata(1,1,:));
                squeeze(diffdata(1,2,:));
                squeeze(diffdata(2,1,:));
                squeeze(diffdata(2,2,:));
            };
    
            rS_params = cell(1,4);
            for k = 1:4
                rS_params{k} = rational(freq, S_params{k}, 'Tolerance', -80);
            end
    
            localModel = struct();
            localModel.rS11 = rS_params{1};
            localModel.rS12 = rS_params{2};
            localModel.rS21 = rS_params{3};
            localModel.rS22 = rS_params{4};
    
            xtModels{i} = localModel;
        end
    end
    
    crosstalkModels = repmat(struct('rS11', [], 'rS12', [], 'rS21', [], 'rS22', []), 1, numXT);
    for i = 1:numXT
        if xtNeedFit(i)
            model = xtModels{i};
            save(xtCachePaths{i}, 'model', '-v7.3');
            fprintf('[INFO] Saved crosstalk model: %s\n', filenames{i});
        else
            data = load(xtCachePaths{i}, 'model');
            model = data.model;
            fprintf('[INFO] Loaded crosstalk model: %s\n', filenames{i});
        end
        crosstalkModels(i) = model;
    end
    
    % ---- Precompute ----
    % Generate Input (input is the time-domain input signal; t_in is the corresponding time vector)
    outputTime = double((1:numSamples)') * ts;
    
    % Generate symbol sequence: all 0s except one pulse at position 1
    input_symbols = zeros(ceil(numSamples / sps), 1);
    input_symbols(10) = 1;
    input = kron(input_symbols, ones(sps, 1));
    Xf = fft(input(:), numSamples);
    
    % Retrieve frequency response (main channel)
    rS11 = channelModel.rS11;
    rS12 = channelModel.rS12;
    rS21 = channelModel.rS21;
    rS22 = channelModel.rS22;
    
    % Generate FFT frequency vector (unshifted, matches fft() ordering)
    Fs = 1 / ts;                  % sampling frequency
    df = Fs / numSamples;         % frequency resolution
    k  = (0:numSamples-1)';       % FFT bin indices
    fftFreqs = k * df;
    fftFreqs(k >= ceil(numSamples/2)) = fftFreqs(k >= ceil(numSamples/2)) - Fs; % Wrap bins above Nyquist to negative frequencies
    w = 2 * pi * fftFreqs(:);
    
    % Driver Filter transfer function
    a = 0.8 / (Tt / dataRate);
    H_df = exp(-(pi * fftFreqs / a).^2);
    
    % Package transfer function
    s = 1j*w;
    H_tx_package = (1+1./(s*Cb)) ./ ((1+s*Ls)+(1+1./(s*Cb)));
    H_tx_package(1) = 1;
    H_rx_package = (1+1./(s*Cd)) ./ ((1+s*Ls)+(1+1./(s*Cd)));
    H_rx_package(1) = 1;
    
    % Base Input Spectrum: build once and reuse
    Xf = H_df(:) .* H_tx_package(:) .* H_rx_package(:) .* Xf;
    
    % Channel S-parameters evaluated on fftFreqs
    S11_f = squeeze(freqresp(rS11, fftFreqs));
    S12_f = squeeze(freqresp(rS12, fftFreqs));
    S21_f = squeeze(freqresp(rS21, fftFreqs));
    S22_f = squeeze(freqresp(rS22, fftFreqs));
    DeltaS_f = S11_f .* S22_f - S12_f .* S21_f;
    
    % RX-BW helpers
    f   = fftFreqs;
    f2  = f.^2;
    f3  = f.^3;
    f4  = f.^4;
    
    % FFE exponent bases
    E_tx = exp(-1j*w.*(0:(numTXFFE-1))/dataRate);   % [Nf x numTXFFE]
    E_rx = exp(-1j*w.*(0:(numRXFFE-1))/dataRate);   % [Nf x numRXFFE]
    
    % VGA helper
    jw = 1j*w;
    
    % Bundle broadcast constants into one struct (clean to pass)
    pre = struct();
    pre.Fs = Fs; pre.df = df; pre.w = w; pre.jw = jw;
    pre.Xf = Xf;
    pre.S11_f = S11_f; pre.S12_f = S12_f; pre.S21_f = S21_f; pre.S22_f = S22_f; pre.DeltaS_f = DeltaS_f;
    pre.f = f; pre.f2 = f2; pre.f3 = f3; pre.f4 = f4;
    pre.E_tx = E_tx; pre.E_rx = E_rx;
    pre.z0 = z0;
    pre.sps = sps;
    pre.numTXFFE = numTXFFE; pre.numRXFFE = numRXFFE;
    pre.numSamples = numSamples; pre.ts = ts;
    
    % Make it a parallel.pool.Constant so each worker has one local copy
    cPre = parallel.pool.Constant(pre);

    % ---- Build anchor-combination tasks ----
    [G1, G2, TXR, RXR] = ndgrid(g1, g2, txRes, rxRes);
    numTasks = numel(G1);
    tasks(numTasks) = struct('g1',[],'g2',[],'txRes',[],'rxRes',[]);
    
    for k = 1:numTasks
        tasks(k).g1    = G1(k);
        tasks(k).g2    = G2(k);
        tasks(k).txRes = TXR(k);
        tasks(k).rxRes = RXR(k);
    end
    
    local_grids = {fp1, fp2, fp3, rxBW, vgaGain};
    
    % ---- Index-space bounds (for discrete splitting later) ----
    grid_sizes = cellfun(@numel, local_grids);
    IDX_BOUNDS = [ones(1, numel(local_grids)); grid_sizes];  % [2 x d], integer ranges per dim
    TOTAL_LOCAL_POINTS = prod(grid_sizes);
    pruneSettings.coarse_samples = min(pruneSettings.coarse_samples, TOTAL_LOCAL_POINTS);  % avoid asking for more than exist
    
    fprintf('[INFO] Pruning over %d anchor combos; local search per worker.\n', numTasks);
    fprintf('[INFO] Local grid sizes: fp1=%d, fp2=%d, fp3=%d, rxBW=%d, vgaGain=%d (total %d)\n', ...
        grid_sizes(1), grid_sizes(2), grid_sizes(3), grid_sizes(4), grid_sizes(5), TOTAL_LOCAL_POINTS);
    
    % ---- Static args to pass ----
    staticArgs = struct();
    staticArgs.outputTime = outputTime;
    staticArgs.ts         = ts;
    staticArgs.trackPre   = trackPre;
    staticArgs.trackPost  = trackPost;
    staticArgs.dataRate   = dataRate;
    staticArgs.pam        = pam;
    staticArgs.txSNDR     = txSNDR;
    staticArgs.rxPSD      = rxPSD;
    staticArgs.sps        = sps;
    staticArgs.numTXFFE   = numTXFFE;
    staticArgs.numRXFFE   = numRXFFE;
    staticArgs.numRXDFE   = numRXDFE;
    staticArgs.vgaBW      = vgaBW;
    staticArgs.df         = 1/(ts*numSamples);
    
    % feature mapping for surrogate inside the worker (log10 on freq-like dims)
    feat_from_phys = @(Xphys) [ ...
        log10(Xphys(:,1)), ...   % fp1
        log10(Xphys(:,2)), ...   % fp2
        log10(Xphys(:,3)), ...   % fp3
        log10(Xphys(:,4)), ...   % rxBW
        Xphys(:,5)        ...    % vgaGain (dB)
    ];

    % ---- Parallelism over anchors; pruning inside each worker ---- 
    if benchmark
        bestPerTask(numTasks) = struct( ...
            'best_snr',      -Inf, ...
            'best_locals',   [],  ...
            'anchor',        [],  ...
            'nodes_visited', 0,   ...
            'bsf_hist',      [],  ...
            'nodes_hist',    [],  ...
            'sigma_hist',    [],  ...
            'epoch_hist',    [],  ...
            'X_log',         [],  ...
            'y_log',         [],  ...
            'yhat_log',      []   ...
        );
    else
        bestPerTask(numTasks) = struct( ...
            'best_snr',      -Inf, ...
            'best_locals',   [],   ...
            'anchor',        []    ...
        );
    end
    dq = parallel.pool.DataQueue;
    updateProgress(0, true);
    
    % register progress callback (executes on client when send(dq, ...) is called)
    afterEach(dq, @(~) updateProgress(numTasks));
    
    %% ==== BnB starts ====
    % ---- (Optional) estimate anchor potentials (cheap pilot runs) ----
    if pruneSettings.pop_scheduling
        anchor_potentials = zeros(1, numTasks);
        fprintf('[INFO] Estimating anchor potentials with %d pilot samples each...\n', pruneSettings.pilot_samples);
    
        pilotSettings = pruneSettings;
        pilotSettings.coarse_samples   = min(pruneSettings.pilot_samples, pruneSettings.coarse_samples);
        pilotSettings.max_refine_nodes = 0;
        pilotSettings.ub_sigma_factor  = 0;
        pilotSettings.bsf              = -inf;
    
        parfor t = 1:numTasks
            pilot_res = prune_worker_for_anchor( ...
                        tasks(t), ...
                        local_grids, ...
                        IDX_BOUNDS, ...
                        pilotSettings, ...
                        cPre, ...
                        staticArgs, ...
                        feat_from_phys, ...
                        benchmark ...
            );

            bestPerTask(t) = pilot_res;

            % Use pilot best_snr as potential score
            anchor_potentials(t) = pilot_res.best_snr;
        end
    else
        % If no population scheduling, we won't use this, but define for completeness
        anchor_potentials = zeros(1, numTasks);
    end

    if ~pruneSettings.pop_scheduling
        % ==== ORIGINAL BEHAVIOR ====
        fprintf('[INFO] Running %d anchors (no population scheduling).\n', numTasks);
    
        parfor t = 1:numTasks
            res = prune_worker_for_anchor( ...
                        tasks(t), ...
                        local_grids, ...
                        IDX_BOUNDS, ...
                        pruneSettings, ...
                        cPre, ...
                        staticArgs, ...
                        feat_from_phys, ...
                        benchmark ...
            );
    
            bestPerTask(t) = res;
            send(dq, 1);
        end
        fprintf('\n');
    
    else
        % ==== Population/batch scheduling with priorities ====
        fprintf('[INFO] Running population-based batch scheduling over %d anchors.\n', numTasks);
    
        % Global best-so-far across ALL anchors
        global_bsf = max([bestPerTask.best_snr]);
    
        % Track which anchors have been fully processed
        anchor_done = false(1, numTasks);
    
        % You can make this configurable if you want
        batch_size = pruneSettings.batch_size;
    
        while true
            remaining_idx = find(~anchor_done);
            if isempty(remaining_idx)
                break;  % all anchors processed
            end
    
            % ---- Select next batch of anchors by descending potential ----
            [~, order] = sort(anchor_potentials(remaining_idx), 'descend');
            remaining_sorted = remaining_idx(order);
    
            batch_idx = remaining_sorted(1:min(batch_size, numel(remaining_sorted)));
            numInBatch = numel(batch_idx);
    
            fprintf('[INFO] Running batch with %d anchors; global_bsf = %.4f dB\n', ...
                    numInBatch, global_bsf);
    
            % Preallocate containers for parfor
            batchResults(numInBatch) = bestPerTask(1);  %#ok<AGROW>
            batchIndices             = zeros(1, numInBatch);
    
            % Broadcast current best-so-far into this batch's pruneSettings
            batchSettings     = pruneSettings;
            batchSettings.bsf = global_bsf;
    
            % ---- Parallel over anchors in this batch ----
            parfor b = 1:numInBatch
                t = batch_idx(b);
    
                res = prune_worker_for_anchor( ...
                            tasks(t), ...
                            local_grids, ...
                            IDX_BOUNDS, ...
                            batchSettings, ...
                            cPre, ...
                            staticArgs, ...
                            feat_from_phys, ...
                            benchmark ...
                );
    
                batchResults(b) = res;
                batchIndices(b) = t;
                send(dq, 1);
            end
    
            % ---- Integrate batch results, update global_bsf ----
            for b = 1:numInBatch
                t   = batchIndices(b);
                res = batchResults(b);

                if ~isempty(res.best_locals), bestPerTask(t) = res; end
                
                anchor_done(t) = true;
    
                if res.best_snr > global_bsf
                    global_bsf = res.best_snr;
                end
            end
    
            fprintf('[INFO] Completed batch; updated global_bsf = %.4f dB\n', global_bsf);
        end
    end
    
    % ---- Pick global best ----
    [~, kbest] = max([bestPerTask.best_snr]);
    BEST = bestPerTask(kbest);
    fprintf('\n=== Global best SNR: %.4f dB ===\n', BEST.best_snr);
    fprintf(' Anchors: g1=%g dB, g2=%g dB, txRes=%g Ω, rxRes=%g Ω\n', ...
            BEST.anchor.g1, BEST.anchor.g2, BEST.anchor.txRes, BEST.anchor.rxRes);
    fprintf(' Locals : fp1=%.3g Hz, fp2=%.3g Hz, fp3=%.3g Hz, rxBW=%.3g Hz, vgaGain=%g dB\n', ...
            BEST.best_locals);

    % (Optional) save the simulation results
    if save_
        toSave = struct('channel'  , channelFilename,...
                        'txRes'    , BEST.anchor.txRes,...
                        'rxRes'    , BEST.anchor.rxRes,...
                        'Cd'       , Cd,...
                        'Ls'       , Ls,...
                        'Cb'       , Cb,...
                        'dataRate' , dataRate,...
                        'pam'      , string(pam),...
                        'Tt'       , Tt,...
                        'txSNDR'   , txSNDR,...
                        'rxPSD'    , rxPSD * 1e9,...
                        'numTXFFE' , numTXFFE,...
                        'numRXFFE' , numRXFFE,...
                        'numRXDFE' , numRXDFE,...
                        'trackPre' , trackPre,...
                        'trackPost', trackPost,...
                        'plotPre'  , simSettings.plotPre,...
                        'plotPost' , simSettings.plotPost,...
                        'samplesPerSymb', string(sps),...
                        'g1' , BEST.anchor.g1,...
                        'g2' , BEST.anchor.g2,...
                        'fp1', BEST.best_locals(1),...
                        'fp2', BEST.best_locals(2),...
                        'fp3', BEST.best_locals(3),...
                        'vgaGain', BEST.best_locals(5),...
                        'vgaBW'  , vgaBW,...
                        'rxBW'   , BEST.best_locals(4));
        tstr = string(datetime('now', 'Format','uuuuMMdd''T''HHmmss'));
        fname = 'save_'+ tstr;
        save(fname, 'toSave');
        fprintf('\n[SAVE] Results saved to "%s.mat"\n', fname);
    end
    
    % (Optional) generate performance assessment plots
    if plot_
        fprintf('\n=== Generating plots for %s ===\n', channelFilename);
        % ---- Pack simulation parameters ----
        simSettings.rxPSD = rxPSD * 1e9;
        simSettings.z0 = z0;
        simSettings.zs = BEST.anchor.txRes;
        simSettings.zl = BEST.anchor.rxRes;
        simSettings.channelFilename = channelFilename;
        simSettings.crosstalkFilenames = crosstalkFilenames;
        simResources.channel = channelModel;
        simResources.crosstalk = crosstalkModels;

        % ---- Recover the calculated parameters ----
        simResult = GenerateInput(simSettings, false);
        
        simResult = ApplyDriverFilter(simResult, simSettings);
        DisplayFreqResponse(simSettings, axIn.freqResp);
        
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        DisplayOutput(simResult, simSettings, 'Pulse Response at Driver Filter Output', axIn.pulse_drvOut);
        
        simResult = ApplyChannel(simResult, simSettings, simResources);
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        DisplayOutput(simResult, simSettings, 'Pulse Response at Channel Output (w/o TX FFE)', axIn.pulse_chOut);
        
        simResult = ApplyPackage(simResult, simSettings);
        simResult.rxBW = BEST.best_locals(4);
        simResult = ApplyReceiverBW(simResult);
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        DisplayOutput(simResult, simSettings, 'Pulse Response at CTLE Input after RX Bandwidth Limitation', axIn.pulse_rxBWIn);
        
        simResult.eq.ctle.g1  = BEST.anchor.g1;
        simResult.eq.ctle.g2  = BEST.anchor.g2;
        simResult.eq.ctle.fp1 = BEST.best_locals(1);
        simResult.eq.ctle.fp2 = BEST.best_locals(2);
        simResult.eq.ctle.fp3 = BEST.best_locals(3);
        simResult = ApplyCTLE(simResult);
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        DisplayOutputComparison(simResult, simSettings, 'Pulse Response at VGA Input with and without CTLE','w/o CTLE','w/ CTLE', axIn.pulse_ctleCmp);
        
        simResult.eq.vga.gain = BEST.best_locals(5);
        simResult.eq.vga.bw = 1e12;
        simResult = ApplyVGA(simResult);
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        DisplayOutput(simResult, simSettings, 'Pulse Response at VGA Output', axIn.pulse_vgaOut);
        
        simResult.eq.tapsTXFFE = AdaptTransmitterFFE(simResult,simSettings);
        simResult = ApplyFFE(simResult,simResult.eq.tapsTXFFE,simSettings);
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        plotTitle = sprintf('Pulse Response at VGA Output with %d-Tap TX FFE', simSettings.numTXFFE);
        DisplayOutput(simResult, simSettings, plotTitle, axIn.pulse_txffeOut);
        
        simResult.eq.tapsDFE = ExtractAlpha(simResult,simSettings);
        [simResult.eq.tapsRXFFE,simResult.optSamplingPoint] = AdaptReceiverFFE(simResult,simSettings);
        simResult = ApplyFFE(simResult,simResult.eq.tapsRXFFE,simSettings);
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        plotTitle = sprintf('Pulse Response at DFE Input with %d-Tap TX FFE and %d-Tap RX FFE', simSettings.numTXFFE, simSettings.numRXFFE);
        DisplayOutput(simResult, simSettings, plotTitle, axIn.pulse_rxffeOut);
        
        simResult.eq.thresh = max(simResult.cursorValues)/2;
        simResult.eq.tapsDFE = ExtractAlpha(simResult,simSettings);
        simResult = ApplyDFE(simResult,simSettings);
        [simResult.cursorTimes, simResult.cursorValues] = ExtractCursors(simResult, simSettings);
        plotTitle = sprintf('Pulse Response at Slicer Input with %d-Tap DFE', simSettings.numRXDFE);
        DisplayOutput(simResult,simSettings,plotTitle, axIn.pulse_dfeIn);
        
        pltSettings = GeneratePltSettings(simResult);
        simResult = GeneratePDF2D(simResult, simSettings, pltSettings, simResources);
        DisplayPDF2D(simResult, pltSettings, axIn.pdf2d);
        
        simResult.pdf3D = GeneratePDF3D(simResult, simSettings, pltSettings, simResources);
        DisplayPDF3D(simResult, simSettings, pltSettings, axIn.pdf3d);
        fprintf('=== Finished generating plots for %s ===\n', channelFilename);
    end

end

%% === A single worker that run for its anchor ===
function res = prune_worker_for_anchor(anchor, local_grids, IDX_BOUNDS, pruneSettings, cPre, staticArgs, feat_from_phys, benchmark)
% anchor: struct with fields g1, g2, txRes, rxRes (tasks) 
% local_grids: {fp1, fp2, fp3, rxBW, vgaGain} (each a vector of legal values) 
% IDX_BOUNDS: [2 x d] integer bounds over indices (lo; hi), d=5 
% pruneSettings: pruning config 
% cPre: parallel.pool.Constant with precomputed broadcast data 
% staticArgs: fixed settings (pam, txSNDR, etc.) 
% feat_from_phys: @(Xphys) -> feature matrix (e.g., log10(freqs), gain)
% Light-refit policy: refit surrogate (globally) after each region split/enumeration

    pre = cPre.Value;
    lo = IDX_BOUNDS(1,:); hi = IDX_BOUNDS(2,:);
    total_pts = prod(hi - lo + 1);
    N0 = min(pruneSettings.coarse_samples, total_pts);

    % === Logging for surrogate scatter plot ===
    X_log = [];     % physical coordinates
    y_log = [];     % true SNR
    yhat_log = [];  % surrogate prediction at insertion time

    % --- 0) Coarse sampling
    I0 = discrete_lhs_idx(local_grids, N0);
    X0 = idx2phys(I0, local_grids);
    F0 = feat_from_phys(X0);

    y0 = zeros(N0,1);
    bsf = pruneSettings.bsf; best_x = [];
    
    for i = 1:N0
        yi = evaluate_snr_for_params(anchor, X0(i,:), pre, staticArgs);
        y0(i) = yi;
        
        % surrogate prediction BEFORE fitting = NaN (coarse stage)
        X_log  = [X_log;  X0(i,:)];          %#ok<AGROW>
        y_log  = [y_log;  yi];               %#ok<AGROW>
        yhat_log = [yhat_log; NaN];          %#ok<AGROW>

        if yi > bsf, bsf = yi; best_x = X0(i,:); end
    end

    % --- Init incremental ridge (freeze mu,sigma from F0)
    S = ridge2_init(F0, y0, pruneSettings.lambda_ridge);

    % --- Convergence / surrogate history (for plots) ---
    % Record best-so-far SNR, nodes visited, and surrogate RMSE vs epoch
    if benchmark
        nodes_visited = N0;              % track number of function evals
        bsf_hist      = bsf;             % best-so-far SNR after coarse stage
        nodes_hist    = nodes_visited;   % corresponding nodes visited
        sigma_hist    = S.sigma_resid;   % surrogate RMSE after coarse stage
        epoch_hist    = S.epoch;         % usually starts at 1
    end

    % --- 2) Region queue
    boxI = IDX_BOUNDS;

    Q = struct('boxI', boxI, 'ub', Inf, 'epoch', S.epoch);
    Q(1) = update_region_ub_idx_inc(Q(1), local_grids, feat_from_phys, S, pruneSettings, bsf);

    nodes_expanded = 0;
    MAX_ENUM = max(pruneSettings.region_min_evals, 1);

    while ~isempty(Q) && nodes_expanded < pruneSettings.max_refine_nodes
        % Pop best UB
        [~,ix] = max([Q.ub]); R = Q(ix); Q(ix) = [];

        % Lazy refresh if surrogate updated since R.ub was computed
        if R.epoch < S.epoch
            R = update_region_ub_idx_inc(R, local_grids, feat_from_phys, S, pruneSettings, bsf);
            R.epoch = S.epoch;
            Q(end+1) = R; %#ok<AGROW>
            continue;
        end

        if R.ub <= bsf
            continue; 
        else
            % fprintf('[INFO] Pruned region.\n');
        end

        % Small region → exact enumeration
        [ptsI, count] = enumerate_idx_points(R.boxI, local_grids, MAX_ENUM);
        if ~isempty(ptsI) && count <= pruneSettings.region_min_evals
            X = idx2phys(ptsI, local_grids);
            y_new = zeros(size(X,1),1);
            for i = 1:size(X,1)
                yi = evaluate_snr_for_params(anchor, X(i,:), pre, staticArgs);
                y_new(i) = yi;

                % --- surrogate prediction BEFORE update ---
                F_i = feat_from_phys(X(i,:));
                yhat_i = ridge2_predict(F_i, S);
        
                % log
                X_log  = [X_log;  X(i,:)];        %#ok<AGROW>
                y_log  = [y_log;  yi];            %#ok<AGROW>
                yhat_log = [yhat_log; yhat_i];    %#ok<AGROW>

                if yi > bsf, bsf = yi; best_x = X(i,:); end
                if benchmark, nodes_visited = nodes_visited + 1; end
            end
            % Incremental update with new batch
            F_new = feat_from_phys(X);
            S = ridge2_add_batch(S, F_new, y_new);

            % --- update convergence history after this batch ---
            if benchmark
                bsf_hist(end+1)   = bsf;                  %#ok<AGROW>
                nodes_hist(end+1) = nodes_visited;        %#ok<AGROW>
                sigma_hist(end+1) = S.sigma_resid;        %#ok<AGROW>
                epoch_hist(end+1) = S.epoch;              %#ok<AGROW>
                nodes_expanded = nodes_expanded + 1;
            end
            continue;
        end

        % Otherwise evaluate center+corners
        [cornersI, centerI] = region_idx_corners_center(R.boxI);
        repsI = [centerI; cornersI];
        Xrep  = idx2phys(repsI, local_grids);

        y_new = zeros(size(Xrep,1),1);
        for i = 1:size(Xrep,1)
            yi = evaluate_snr_for_params(anchor, Xrep(i,:), pre, staticArgs);
            y_new(i) = yi;
            if yi > bsf, bsf = yi; best_x = Xrep(i,:); end
            if benchmark
                nodes_visited = nodes_visited + 1;        % *** NEW: count these evals ***
            end
        end
        % Incremental update with new batch
        F_new = feat_from_phys(Xrep);
        S = ridge2_add_batch(S, F_new, y_new);

        % --- update convergence history after this batch ---
        if benchmark
            bsf_hist(end+1)   = bsf;                  %#ok<AGROW>
            nodes_hist(end+1) = nodes_visited;        %#ok<AGROW>
            sigma_hist(end+1) = S.sigma_resid;        %#ok<AGROW>
            epoch_hist(end+1) = S.epoch;              %#ok<AGROW>
        end

        % Split and push children (UBs with the UPDATED S)
        [B1, B2] = split_idx_longest(R.boxI);
        C1.boxI = B1; C2.boxI = B2;

        C1 = update_region_ub_idx_inc(C1, local_grids, feat_from_phys, S, pruneSettings, bsf);
        C1.epoch = S.epoch;
        C2 = update_region_ub_idx_inc(C2, local_grids, feat_from_phys, S, pruneSettings, bsf);
        C2.epoch = S.epoch;

        if C1.ub > bsf
            Q(end+1) = C1; %#ok<AGROW>
        else 
            % fprintf('[INFO] Pruned region.\n'); 
        end

        if C2.ub > bsf
            Q(end+1) = C2; %#ok<AGROW>
        else 
            % fprintf('[INFO] Pruned region.\n'); 
        end 

        nodes_expanded = nodes_expanded + 1;
    end

    res.best_snr      = bsf;
    res.best_locals   = best_x;
    res.anchor        = anchor;

    if benchmark
        res.nodes_visited = nodes_visited;
        res.X_log         = X_log;
        res.y_log         = y_log;
        res.yhat_log      = yhat_log;
        res.bsf_hist      = bsf_hist;       % [n_iter x 1] best-so-far SNR
        res.nodes_hist    = nodes_hist;     % [n_iter x 1] nodes visited at each update
        res.sigma_hist    = sigma_hist;     % [n_iter x 1] sigma_resid trajectory
        res.epoch_hist    = epoch_hist;     % [n_iter x 1] surrogate epoch index
    end
end


function R = update_region_ub_idx_inc(R, grids, feat_from_phys, S, pruneSettings, bsf)
% UB from current incremental surrogate at center+corners
    [cornersI, centerI] = region_idx_corners_center(R.boxI);
    repsI = [centerI; cornersI];
    X     = idx2phys(repsI, grids);
    F     = feat_from_phys(X); 
    yhat  = ridge2_predict(F, S);

    spread = sqrt(mean((yhat - mean(yhat)).^2));
    R.ub = max(yhat) + pruneSettings.ub_sigma_factor * max(spread, S.sigma_resid);
    if R.ub <= bsf, R.ub = -Inf; end
end

%% === Per-Point Evaluation (discrete-worker ready) ===
function snr_db = evaluate_snr_for_params(anchor, locals, pre, SA)
% anchor: struct with g1,g2,txRes,rxRes
% locals: [fp1 fp2 fp3 rxBW vgaGain]
% pre:    broadcast constants (cPre.Value)
% SA:     staticArgs (pam, txSNDR, rxPSD, sps, numTXFFE/RXFFE/DFE, vgaBW, df, dataRate, trackPre/trackPost, etc.)

    try
        % -------- Unpack inputs --------
        g1  = anchor.g1;    g2  = anchor.g2;
        zs  = anchor.txRes; zl  = anchor.rxRes;

        fp1 = locals(1);  fp2 = locals(2);  fp3 = locals(3);
        rxBW = locals(4); vgaGain = locals(5);

        % Safe guards
        if any([fp1,fp2,fp3,rxBW] <= 0) || any(~isfinite([fp1,fp2,fp3,rxBW]))
            snr_db = -Inf; return;
        end
        if ~isfinite(g1) || ~isfinite(g2) || abs(g1)+abs(g2) > 160  % sanity on gains
            snr_db = -Inf; return;
        end

        % Short-hands from structs
        % outputTime = SA.outputTime;
        % ts        = SA.ts;
        sps       = SA.sps;
        trackPre  = SA.trackPre;
        trackPost = SA.trackPost;
        numTXFFE  = SA.numTXFFE;
        numRXFFE  = SA.numRXFFE;
        numRXDFE  = SA.numRXDFE;
        vgaBW     = SA.vgaBW;
        df        = SA.df;
        pam       = SA.pam;
        txSNDR    = SA.txSNDR;
        rxPSD     = SA.rxPSD;

        % -------- Channel (uses precomputed freq samples) --------
        Gamma1     = (2*zs - 2*pre.z0) / (2*zs + 2*pre.z0);
        Gamma2     = (2*zl - 2*pre.z0) / (2*zl + 2*pre.z0);
        numerator  = pre.S21_f .* (1 - Gamma1) .* (1 + Gamma2);
        denominator= 1 - pre.S11_f .* Gamma1 - pre.S22_f .* Gamma2 + (Gamma1*Gamma2).*pre.DeltaS_f;
        H_ch       = numerator ./ denominator;

        % Start from precomputed base spectrum (driver + package + FFT)
        Yf = H_ch(:) .* pre.Xf;

        % -------- RX BW filter --------
        x    = 1./rxBW; x2 = x*x; x3 = x2*x; x4 = x2*x2;
        denr = 1 - 3.4142*(pre.f2 * x2) + (pre.f4 * x4);
        deni = 2.6131*((pre.f * x) - (pre.f3 * x3));
        H_bw = 1 ./ (denr + 1j*deni);
        Yf   = Yf .* H_bw;

        % -------- CTLE --------
        ctleGain = 10^((g1 + g2)/20);
        fz1 = fp1 * 10^(g1/20);
        fz2 = fp2 * 10^(g2/20);
        wz1 = 2*pi*fz1; wz2 = 2*pi*fz2;
        wp1 = 2*pi*fp1; wp2 = 2*pi*fp2; wp3 = 2*pi*fp3;

        H_ctle = ctleGain .* (1 + 1j*pre.w/wz1) .* (1 + 1j*pre.w/wz2) ./ ...
                             ((1 + 1j*pre.w/wp1) .* (1 + 1j*pre.w/wp2) .* (1 + 1j*pre.w/wp3));
        Yf = Yf .* H_ctle;

        % -------- VGA --------
        wc    = 2*pi*vgaBW;
        H_vga = 10^(vgaGain/20) * (wc ./ (pre.jw + wc));
        Yf    = Yf .* H_vga;

        % -------- TD waveform --------
        output = real(ifft(Yf));

        % -------- Cursors (initial) --------
        [~, mainIdx] = max(output);
        tapIdx  = mainIdx + (-trackPre:trackPost) * sps;
        tapIdx  = tapIdx(tapIdx>=1 & tapIdx<=numel(output));
        cursors = output(tapIdx);           % [V]

        % -------- TX FFE (projection style) --------
        [~, mI]  = max(cursors);
        firstI   = max(1, mI - numTXFFE + 1);
        h        = cursors(firstI:mI).';    % row vector

        N   = numTXFFE;
        Hm  = zeros(N, 2*N - 1);
        for i = 1:N, Hm(i, i:i+N-1) = h; end

        gstar           = zeros(1, size(Hm,2));
        gstar(end)      = h(end);
        tx_ffe_taps     = gstar * Hm' / (Hm * Hm');
        tx_ffe_taps     = tx_ffe_taps / sum(abs(tx_ffe_taps));  % normalize TX swing

        % Apply TX FFE (discrete-time)
        tapsU = zeros(1, (length(tx_ffe_taps)-1)*sps + 1);
        tapsU(1:sps:end) = tx_ffe_taps;
        output = conv(output, tapsU, 'same');

        % -------- Cursors (after TX FFE) --------
        [~, mainIdx] = max(output);
        tapIdx  = mainIdx + (-trackPre:trackPost) * sps;
        tapIdx  = tapIdx(tapIdx>=1 & tapIdx<=numel(output));
        cursors = output(tapIdx);

        % -------- DFE alpha(s) for RX FFE co-opt --------
        [~, mI] = max(cursors);
        tapsDFE = zeros(numRXDFE,1);
        kmax = min(numRXDFE, numel(cursors)-mI);
        if kmax > 0
            tapsDFE(1:kmax) = cursors(mI+1:mI+kmax);
        end

        % -------- RX FFE (MMSE with shaped noise) --------
        H_total  = abs(H_bw .* H_ctle .* H_vga).^2;
        sigma_n2 = rxPSD / 2 * sum(H_total) * df;

        minMMSE = Inf;  w_opt = zeros(numRXFFE,1);
        X = zeros(numRXFFE, numRXFFE + length(cursors) - 1);
        for row = 1:numRXFFE
            X(row, row:row+length(cursors)-1) = cursors;
        end
        ylen = size(X,2);

        for i = 1:ylen
            y = zeros(ylen,1); y(i) = 1;
            for j = 1:length(tapsDFE)
                idx = i + j;
                if idx <= ylen, y(idx) = tapsDFE(j); end
            end

            A = X*X.'; b = X*y;
            if rcond(A) < 1e-6
                A = A + sigma_n2 * eye(size(A));
            end
            wi = A \ b;

            yhat = X.' * wi;
            mmse = norm(yhat - y)^2 + sigma_n2 * norm(wi)^2;

            if mmse < minMMSE
                minMMSE = mmse; w_opt = wi;
            end
        end

        if norm(w_opt) > 0
            rx_ffe_taps = w_opt / norm(w_opt);
        else
            rx_ffe_taps = w_opt;
        end

        % Apply RX FFE
        tapsU = zeros(1, (length(rx_ffe_taps)-1)*sps + 1);
        tapsU(1:sps:end) = rx_ffe_taps;
        output = conv(output, tapsU, 'same');

        % -------- Post-FFE cursors & DFE (simple symbol-spaced) --------
        [mainValue, mainIdx] = max(output);
        tapIdx  = mainIdx + (-trackPre:trackPost) * sps;
        tapIdx  = tapIdx(tapIdx>=1 & tapIdx<=numel(output));
        cursors = output(tapIdx);

        thresh = mainValue/2;

        [~, mI] = max(cursors);
        tapsDFE = zeros(numRXDFE,1);
        kmax = min(numRXDFE, numel(cursors)-mI);
        if kmax > 0
            tapsDFE(1:kmax) = cursors(mI+1:mI+kmax);
        end

        outputDFE = output;
        detected  = zeros(size(output));
        n_start   = mod(mainIdx - 1, sps) + 1;

        for n = n_start:sps:length(output)
            detected(n) = (outputDFE(n) > thresh)*2 - 1; % +1 / -1
            for k = 1:length(tapsDFE)
                dIdx = n + (k-0.5)*sps;
                if dIdx <= length(output) && detected(n) == 1
                    r = dIdx:min(dIdx + sps - 1, length(output));
                    outputDFE(r) = outputDFE(r) - tapsDFE(k)*detected(n);
                end
            end
        end
        output = outputDFE;

        % Final cursors
        [mainValue, mainIdx] = max(output);
        tapIdx  = mainIdx + (-trackPre:trackPost) * sps;
        tapIdx  = tapIdx(tapIdx>=1 & tapIdx<=numel(output));
        cursors = output(tapIdx);

        % -------- SNR computation (freq-domain integrals) --------
        % TX/RX noise PSDs
        P_signal  = (1/3) * (pam + 1) / (pam - 1);
        P_noise_tx= P_signal / (10^(txSNDR/10));
        txPSD     = P_noise_tx / SA.dataRate;  % Two-sided TX PSD across Nyquist band

        H_tx_ffe = pre.E_tx * tx_ffe_taps(:);
        H_rx_ffe = pre.E_rx * rx_ffe_taps(:);

        H_tx = H_ch(:) .* H_bw(:) .* H_ctle(:) .* H_vga(:);
        G_tx = sum(abs(H_tx_ffe).^2 .* abs(H_tx).^2 .* abs(H_rx_ffe).^2) * df;

        H_rx = H_bw(:) .* H_ctle(:) .* H_vga(:);
        G_rx = sum(abs(H_rx).^2 .* abs(H_rx_ffe).^2) * df;

        TXNoiseVar = txPSD * G_tx;
        RXNoiseVar = rxPSD / 2 * G_rx;

        pamVar = (1/3) * (pam + 1) / (pam - 1);
        signal_power   = mainValue^2 * pamVar;
        residual_power = sum(cursors.^2) * pamVar - signal_power;

        snr_db = 10*log10(signal_power / (residual_power + TXNoiseVar + RXNoiseVar));

        % NaN/Inf guard
        if ~isfinite(snr_db); snr_db = -Inf; end

    catch ME
        % Print the error information
        fprintf(2, '[ERROR] %s (line %d): %s\n', ...
            ME.stack(1).name, ME.stack(1).line, ME.message);
        snr_db = -Inf;  % fail-safe so pruning can continue
    end
end

%% === Helper functions (surrogate + regions) ===
function updateProgress(total, reset)
    % updateProgress(total)       -> increments
    % updateProgress(total, true) -> resets counter to 0
    persistent n
    if nargin > 1 && reset
        n = 0;
        return;
    end

    if isempty(n)
        n = 0;
    end
    n = n + 1;
    fprintf('[INFO] Anchor workers progress: %d/%d\n', n, total);
    if n == total
        fprintf('\n'); % newline after completion
    end
end

function I = discrete_lhs_idx(grids, N, rngseed)
% Latin hypercube over integer index sets of discrete grids
% grids: 1xd cell, each a row vector of allowed values
% returns I: (N x d) integer indices into each grid{k}
    if nargin >= 3 && ~isempty(rngseed), rng(rngseed); end
    d = numel(grids);
    I = zeros(N, d);
    for k = 1:d
        Mk = numel(grids{k});
        % Build N strata over 1..Mk
        edges = round(linspace(1, Mk+1, N+1));
        idx_k = zeros(N,1);
        for i = 1:N
            lo = edges(i); hi = edges(i+1)-1;
            if lo > hi, lo = max(1, min(Mk, lo)); hi = lo; end
            if lo == hi
                idx_k(i) = lo;
            else
                idx_k(i) = randi([lo, hi]);
            end
        end
        I(:,k) = idx_k(randperm(N));  % permute for cross-dim pairing
    end
end

function X = idx2phys(I, grids)
% Map index matrix (N x d) to physical values via grids
    N = size(I,1); d = numel(grids);
    X = zeros(N, d);
    for k = 1:d
        X(:,k) = grids{k}(I(:,k)); 
    end
end

function [cornersI, centerI] = region_idx_corners_center(boxIdx)
% boxIdx: [2 x d] integer bounds inclusive (lo; hi)
% returns cornersI: (2^d x d) integer corner indices, and integer center
    lo = boxIdx(1,:); hi = boxIdx(2,:);
    d = numel(lo);
    C = dec2bin(0:(2^d-1))-'0';  % 0/1 corner flags
    cornersI = zeros(2^d, d);
    for r = 1:size(C,1)
        cornersI(r,:) = lo + C(r,:).*(hi - lo);
    end
    centerI = floor((lo + hi)/2);
end

function [L1, L2] = split_idx_longest(boxIdx)
% Split integer box along dimension with the most remaining indices
    lo = boxIdx(1,:); hi = boxIdx(2,:);
    [~,k] = max(hi - lo);
    mid = floor((lo(k) + hi(k))/2);
    L1 = boxIdx; L2 = boxIdx;
    L1(2,k) = mid;
    L2(1,k) = mid + 1;
end

function [ptsI, count] = enumerate_idx_points(boxIdx, grids, maxCap)
% Enumerate all index tuples in integer box (cap to avoid explosion)
    d = numel(grids);
    sizes = boxIdx(2,:) - boxIdx(1,:) + 1;
    count = prod(sizes);
    if count > maxCap, ptsI = []; return; end
    ranges = cell(1,d);
    for k = 1:d, ranges{k} = boxIdx(1,k):boxIdx(2,k); end
    [A{1:d}] = ndgrid(ranges{:});
    M = numel(A{1});
    ptsI = zeros(M, d);
    for k = 1:d, ptsI(:,k) = A{k}(:); end
end

function [Phi, mu, sigma] = poly2_design(X)
% Quadratic design matrix with z-score normalization
    [N,d] = size(X);
    mu = mean(X,1);
    sigma = std(X,0,1); sigma(sigma==0)=1;
    Z = (X - mu)./sigma;

    n_lin = d; n_quad = d*(d+1)/2; M = 1 + n_lin + n_quad;
    Phi = zeros(N,M);

    col = 1; Phi(:,col)=1; col=col+1;
    Phi(:,col:col+d-1)=Z; col=col+d;

    for i=1:d
        for j=i:d
            Phi(:,col) = Z(:,i).*Z(:,j); 
            col=col+1;
        end
    end
end

function Phi = poly2_apply(X, mu, sigma)
    [~,d]=size(X);
    Z = (X - mu)./sigma;
    n_lin=d; n_quad=d*(d+1)/2; M=1 + n_lin + n_quad;
    N=size(X,1); Phi=zeros(N,M);
    col=1; Phi(:,col)=1; col=col+1;
    Phi(:,col:col+d-1)=Z; col=col+d;
    for i=1:d
        for j=i:d
            Phi(:,col)=Z(:,i).*Z(:,j); 
            col=col+1;
        end
    end
end

function S = ridge2_init(X0, y0, lambda)
% Initialize incremental quadratic ridge with frozen normalization
% X0: N0×d feature matrix (output of feat_from_phys)
    [Phi, mu, sigma] = poly2_design(X0);      % z-score + quadratic map
    G   = Phi.'*Phi;
    b   = Phi.'*y0;
    yty = y0.'*y0;
    n   = size(X0,1);

    M = size(G,1);
    beta = (G + lambda*eye(M)) \ b;

    S.mu = mu; S.sigma = sigma; S.lambda = lambda;
    S.G = G; S.b = b; S.yty = yty; S.n = n; S.beta = beta;
    S.sigma_resid = ridge2_sigma_resid(S);
    S.epoch = 1;   % model version counter (optional)
end

function S = ridge2_add_batch(S, Xnew, ynew)
% Increment with a batch of new (features, targets)
    if isempty(Xnew), return; end
    Phi = poly2_apply(Xnew, S.mu, S.sigma);
    S.G   = S.G   + Phi.'*Phi;
    S.b   = S.b   + Phi.'*ynew;
    S.yty = S.yty + ynew.'*ynew;
    S.n   = S.n   + size(Xnew,1);

    M = size(S.G,1);
    S.beta = (S.G + S.lambda*eye(M)) \ S.b;  % tiny (≈21×21) solve
    S.sigma_resid = ridge2_sigma_resid(S);
    S.epoch = S.epoch + 1;                   % bump version
end

function s = ridge2_sigma_resid(S)
% Compute global RMSE using only sufficient stats (no raw data)
    beta = S.beta; G = S.G; b = S.b; yty = S.yty; n = max(S.n,1);
    SSE = yty - 2*(beta.'*b) + beta.'*(G*beta);
    SSE = max(SSE, 0);                       % numerical guard
    s = sqrt(SSE / n);
end

function yhat = ridge2_predict(X, S)
% Predict with current model S
    Phi = poly2_apply(X, S.mu, S.sigma);
    yhat = Phi * S.beta;
end