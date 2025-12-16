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

function DisplayPDF3D(simResult, simSettings, pltSettings, axIn)
% Displays 3D PDFs
%
% If axIn is provided, it must be a vector of 5 axes handles:
%   axIn(1) – 3D surface (default view)
%   axIn(2) – 3D surface (heatmap / top view)
%   axIn(3) – SER contour
%   axIn(4) – Horizontal bathtub
%   axIn(5) – Vertical bathtub
%
% If not, the function creates its own figures

    sps = simSettings.sps;
    dT  = 1 / sps;
    pdf3D = simResult.pdf3D;
    SER   = simSettings.targetSER;

    pdfRange = pltSettings.pdfRange;
    dV       = pltSettings.pdfdx;

    % Downsample pdf3D for plotting
    X  = linspace(-0.5, 0.5, sps);
    Y  = pdfRange * 1e3;
    downsampleFactor = 100;
    pdf3D_ds = pdf3D(:, 1:downsampleFactor:end);  % rows = sps
    Y_ds     = Y(1:downsampleFactor:end);         % downsample Y axis
    [X_mesh, Y_mesh] = meshgrid(X, Y_ds);

    mainCursor = max(simResult.cursorValues) * 1e3;  % In mV

    % Decide whether to use external axes
    useExternalAxes = (nargin >= 4) && ~isempty(axIn);

    if useExternalAxes
        % Unpack the axes
        ax_3d      = axIn(1);
        ax_heat    = axIn(2);
        ax_contour = axIn(3);
        ax_bth     = axIn(4);
        ax_btv     = axIn(5);
    end

    % ===== 3D Surface Plot (Default View) =====
    if ~useExternalAxes
        fig1 = figure('Name', '3-D PDF Plot (Default View)');
        ax_3d = axes('Parent', fig1);
    else
        cla(ax_3d);
    end

    surf(ax_3d, X_mesh, Y_mesh, pdf3D_ds', 'EdgeColor', 'none');
    title(ax_3d, '3-D PDF Plot (Default View)', 'Interpreter', 'latex');
    xlabel(ax_3d, 'Time Points (UI)', 'Interpreter', 'latex');
    ylabel(ax_3d, 'Amplitude (mV)', 'Interpreter', 'latex');
    zlabel(ax_3d, 'Probability Density', 'Interpreter', 'latex');
    ylim(ax_3d, [min(Y)*0.2, max(Y)*0.2]);
    set(ax_3d, 'XTick', [-0.5 -0.25 0 0.25 0.5]);
    view(ax_3d, 3);

    % ===== 3D Heatmap (Top-Down View) =====
    if ~useExternalAxes
        fig2 = figure('Name', '3-D PDF Plot (Heatmap)');
        ax_heat = axes('Parent', fig2);
    else
        cla(ax_heat);
    end

    surf(ax_heat, X_mesh, Y_mesh, pdf3D_ds', 'EdgeColor', 'none');
    colormap(ax_heat, 'hot');
    title(ax_heat, '3-D PDF Plot (Heatmap)', 'Interpreter', 'latex');
    xlabel(ax_heat, 'Time Points (UI)', 'Interpreter', 'latex');
    ylabel(ax_heat, 'Amplitude (mV)', 'Interpreter', 'latex');
    zlabel(ax_heat, 'Probability Density', 'Interpreter', 'latex');
    ylim(ax_heat, [min(Y)*0.2, max(Y)*0.2]);
    set(ax_heat, 'XTick', [-0.5 -0.25 0 0.25 0.5]);
    view(ax_heat, 2);

    % ===== SER Contour Plot =====
    if ~useExternalAxes
        fig3 = figure('Name', '3-D Eye Density Contour');
        ax_contour = axes('Parent', fig3);
    else
        cla(ax_contour);
    end

    hold(ax_contour, 'on');
    contour(ax_contour, X, Y_ds, pdf3D_ds', 100);

    keepIdx      = abs(Y_ds) <= mainCursor;
    pdf3D_masked = pdf3D_ds(:, keepIdx);
    Y_trunc      = Y_ds(keepIdx);

    z_thr = FindSERContourThreshold(pdf3D, dT, dV, SER);

    contour(ax_contour, X, Y_trunc, pdf3D_masked', [z_thr, z_thr], ...
            'LineWidth', 2, 'LineColor', 'r');

    colormap(ax_contour, 'parula');
    xlabel(ax_contour, 'Time (UI)', 'Interpreter', 'latex');
    ylabel(ax_contour, 'Amplitude (mV)', 'Interpreter', 'latex');
    set(ax_contour, 'XTick', [-0.5 -0.25 0 0.25 0.5]);
    ylim(ax_contour, [min(Y_ds)*0.2, max(Y_ds)*0.2]);
    xlim(ax_contour, [-0.5, 0.5]);
    hold(ax_contour, 'off');

    % ================= Bathtub Curves =================
    bt = GenerateBathtubCurves(pdf3D, X, Y, dT, dV, mainCursor, ...
                               simSettings.pam, SER, 100);

    nEyes  = simSettings.pam - 1;
    colors = lines(nEyes);

    % ---------- Horizontal Bathtub ----------
    if ~useExternalAxes
        fig4 = figure('Name', 'Horizontal Bathtub Curve');
        for i = 1:nEyes
            ax_i = subplot(nEyes, 1, i, 'Parent', fig4);
            hold(ax_i, 'on');

            left  = bt.horizontal.left{i};
            right = bt.horizontal.right{i};
            ser   = bt.ser_values;

            semilogy(ax_i, left,  ser, '-', 'LineWidth', 2, 'Color', colors(i,:));  % left edge
            semilogy(ax_i, right, ser, '-', 'LineWidth', 2, 'Color', colors(i,:));  % right edge

            [~, idx] = min(abs(ser - SER));
            xLeft  = left(idx);
            xRight = right(idx);
            y      = ser(idx);
            opening = xRight - xLeft;

            plot(ax_i, [xLeft, xRight], [y, y], 'k-', 'LineWidth', 1);
            semilogy(ax_i, [xLeft, xRight], [y, y], 'ko', 'MarkerFaceColor', 'w');

            text(ax_i, mean([xLeft, xRight]), y*1.2, ...
                sprintf('%.3f UI\n', opening), ...
                'HorizontalAlignment', 'center', 'FontSize', 9, ...
                'Color', 'k', 'Interpreter', 'latex');

            set(ax_i, 'YScale', 'log');
            xlim(ax_i, [-0.5, 0.5]);
            ylim(ax_i, [SER / 100, 1]);
            grid(ax_i, 'on');

            ylabel(ax_i, 'SER', 'Interpreter', 'latex');
            legend(ax_i, {sprintf('Eye %d', i)}, ...
                   'Location', 'southeast', 'Interpreter', 'latex');

            if i == nEyes
                xlabel(ax_i, 'Eye Opening (UI)', 'Interpreter', 'latex');
            end
            
            hold(ax_i, 'off');
        end
        sgtitle(fig4, 'Horizontal Bathtub Curve', ...
            'FontWeight', 'bold', 'Interpreter', 'latex');

    else
        % Treat ax_bth as the container we want to draw inside
        parentContainer = ax_bth;
    
        % If it's an axes, delete it and use its parent container
        if isa(parentContainer, 'matlab.graphics.axis.Axes')
            parentContainer = parentContainer.Parent;
        end
    
        % Remove any children in the container (axes, panels, etc.)
        delete(allchild(parentContainer));
    
        for i = 1:nEyes
            ax_i = subplot(nEyes, 1, i, 'Parent', parentContainer);
            hold(ax_i, 'on');
    
            left  = bt.horizontal.left{i};
            right = bt.horizontal.right{i};
            ser   = bt.ser_values;
    
            semilogy(ax_i, left,  ser, '-', 'LineWidth', 2, 'Color', colors(i,:));
            semilogy(ax_i, right, ser, '-', 'LineWidth', 2, 'Color', colors(i,:));
    
            [~, idx] = min(abs(ser - SER));
            xLeft  = left(idx);
            xRight = right(idx);
            y      = ser(idx);
            opening = xRight - xLeft;
    
            plot(ax_i, [xLeft, xRight], [y, y], 'k-', 'LineWidth', 1);
            semilogy(ax_i, [xLeft, xRight], [y, y], 'ko', 'MarkerFaceColor', 'w');
    
            text(ax_i, mean([xLeft, xRight]), y*1.2, ...
                sprintf('%.3f UI\n', opening), ...
                'HorizontalAlignment', 'center', 'FontSize', 9, ...
                'Color', 'k', 'Interpreter', 'latex');
    
            set(ax_i, 'YScale', 'log');
            xlim(ax_i, [-0.5, 0.5]);
            ylim(ax_i, [SER / 100, 1]);
            grid(ax_i, 'on');
    
            ylabel(ax_i, 'SER', 'Interpreter', 'latex');
            legend(ax_i, {sprintf('Eye %d', i)}, ...
                   'Location', 'southeast', 'Interpreter', 'latex');
    
            if i == nEyes
                xlabel(ax_i, 'Eye Opening (UI)', 'Interpreter', 'latex');
            end

            hold(ax_i, 'off');
        end
    
        % Container can be figure, uipanel, or uitab; sgtitle handles all
        sgtitle(parentContainer, 'Horizontal Bathtub Curve', ...
            'FontWeight', 'bold', 'Interpreter', 'latex');
    end


    % ---------- Vertical Bathtub ----------
    if ~useExternalAxes
        fig5 = figure('Name', 'Vertical Bathtub Curves');
        ax_btv = axes('Parent', fig5);
    else
        cla(ax_btv);
    end

    hold(ax_btv, 'on');
    hLegends = gobjects(nEyes, 1);

    for i = 1:nEyes
        top    = bt.vertical.top{i};
        bottom = bt.vertical.bottom{i};
        ser    = bt.ser_values;

        hLegends(i) = semilogx(ax_btv, ser, top, '-', ...
                               'LineWidth', 2, 'Color', colors(i,:));
        semilogx(ax_btv, ser, bottom, '-', ...
                 'LineWidth', 2, 'Color', colors(i,:));

        [~, idx] = min(abs(ser - SER));
        yTop    = top(idx);
        yBottom = bottom(idx);
        x       = ser(idx);
        opening = yTop - yBottom;

        plot(ax_btv, [x, x], [yBottom, yTop], 'k-', 'LineWidth', 1);
        semilogx(ax_btv, ser(idx), [yBottom, yTop], 'ko-', 'MarkerFaceColor', 'w');

        text(ax_btv, ser(idx)*1.1, mean([yTop, yBottom]), ...
            sprintf('%.1f mV', opening), ...
            'VerticalAlignment', 'middle', 'FontSize', 9, ...
            'Color', 'k', 'Interpreter', 'latex');
    end

    set(ax_btv, 'XScale', 'log');
    xlabel(ax_btv, 'SER', 'Interpreter', 'latex');
    ylabel(ax_btv, 'Eye Opening (mV)', 'Interpreter', 'latex');
    ylim(ax_btv, [-mainCursor*1.2, mainCursor*1.2]);
    xlim(ax_btv, [SER / 100, 1]);
    legend(ax_btv, hLegends, ...
           {'Top Eye', 'Middle Eye', 'Bottom Eye'}, ...
           'Location', 'northwest', 'Interpreter', 'latex');
    grid(ax_btv, 'on');
    title(ax_btv, 'Vertical Bathtub Curve', 'Interpreter', 'latex');
    hold(ax_btv, 'off');
end

function z_threshold = FindSERContourThreshold(pdf3D, dx, dy, targetSER)
    % Flatten and sort all PDF values in ascending order
    z = sort(pdf3D(:), 'ascend');

    % Compute volume per bin
    dz = dx * dy;

    % Cumulative integral of increasing density
    cumulative_mass = cumsum(z) * dz;

    % Find first index where mass exceeds SER
    idx = find(cumulative_mass >= targetSER, 1, 'first');

    % Threshold is the z-value where the accumulated tail equals SER
    z_threshold = z(idx);
end

function bt = GenerateBathtubCurves(pdf3D, X, Y, dx, dy, mainCursor, pam, targetSER, numLevels)
    % Precompute constants
    serLevels = logspace(log10(targetSER / 100), log10(0.5), numLevels);
    numEyes = pam - 1;
    levels = linspace(-mainCursor, mainCursor, pam);

    % Preallocate outputs as flat arrays
    left  = nan(numEyes, numLevels);
    right = nan(numEyes, numLevels);
    top   = nan(numEyes, numLevels);
    bottom = nan(numEyes, numLevels);

    % === Parallel Loop ===
    parfor i = 1:numLevels
        thr = FindSERContourThreshold(pdf3D, dx, dy, serLevels(i));
        M = contourc(X, Y, pdf3D', [thr, thr]);

        % Temporary storage for each eye at this SER
        left_i  = nan(1, numEyes);
        right_i = nan(1, numEyes);
        top_i   = nan(1, numEyes);
        bottom_i = nan(1, numEyes);

        idx = 1;
        while idx < size(M,2)
            numPoints = M(2, idx);
            xPoints = M(1, idx+1 : idx+numPoints);
            yPoints = M(2, idx+1 : idx+numPoints);
            idx = idx + numPoints + 1;

            for eye = 1:numEyes
                yLow = levels(eye);
                yHigh = levels(eye+1);
                inBand = yPoints >= yLow & yPoints <= yHigh;

                if any(inBand)
                    xEye = xPoints(inBand);
                    yEye = yPoints(inBand);

                    left_i(eye)   = min([left_i(eye), xEye], [], 'omitnan');
                    right_i(eye)  = max([right_i(eye), xEye], [], 'omitnan');
                    bottom_i(eye) = min([bottom_i(eye), yEye], [], 'omitnan');
                    top_i(eye)    = max([top_i(eye), yEye], [], 'omitnan');
                end
            end
        end

        % Store back into output matrices
        left(:, i)   = left_i;
        right(:, i)  = right_i;
        top(:, i)    = top_i;
        bottom(:, i) = bottom_i;
    end

    % === Reshape results into struct-of-cells ===
    for eye = 1:numEyes
        bt.horizontal.left{eye}  = left(eye, :);
        bt.horizontal.right{eye} = right(eye, :);
        bt.vertical.top{eye}     = top(eye, :);
        bt.vertical.bottom{eye}  = bottom(eye, :);
    end
    bt.ser_values = serLevels;
end
