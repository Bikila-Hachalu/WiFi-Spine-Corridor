%% UD Spine Corridor - AP design (coverage + capacity), channel plan, figures
%  Uses the ray-traced maps saved by run_spine_study.m (no re-tracing needed).
clear; close all;
load("spine_results.mat");                      % S, rxXY, candXY, candInfo, P
[parts, G] = build_spine_geometry(P);
out = strings(0);

% ---------------- Design assumptions ----------------
D.power   = [11 17];      % dBm per radio: 2.4 GHz kept lower than 5 GHz (standard high-density practice)
D.target  = P.targetRSSI; % -67 dBm
D.goal    = 0.95;         % share of corridor that must meet the target
D.noise   = -94;          % dBm noise floor, 20 MHz channel incl. 7 dB noise figure
D.density = 0.25;         % people per m^2 at class change (peak)
D.devices = 1.5;          % WiFi devices per person
D.active  = 0.30;         % share of devices transmitting at the same time
D.perRadio = 35;          % active clients per 5 GHz radio for good airtime
D.ch24 = [1 6 11];  D.ch5 = [36 52 100 116 132 149];

% Rescale ray-traced power to the design power and take the local mean
% (linear average within 1.5 m) to remove single-frequency fading speckle.
near = pdist2(rxXY, rxXY) <= 1.5;
for b = 1:2
    Sd = S{b} + (D.power(b) - P.txPower_dBm(b));
    S{b} = 10*log10((double(near) * 10.^(Sd/10)) ./ sum(near, 2));
end

% ---------------- Capacity requirement ----------------
area   = P.length * P.width;
people = D.density * area;
activeClients = people * D.devices * D.active;
kCap = ceil(activeClients / D.perRadio);

% ---------------- Coverage requirement and placement ----------------
selCov = select_aps(S{2}, D.target, D.goal);       % minimum APs for coverage alone
k = max(numel(selCov), kCap);
stone = find(candInfo.side == "stone");             % practical mounting: stone wall (power + cabling)
glass = find(candInfo.side == "glass");
uni = uniformPick(candInfo, stone, k, P.length);    % baseline: evenly spaced on the stone wall
sel = designPlacement(S, uni, stone, D);            % optimised on the stone wall
selG = designPlacement(S, uniformPick(candInfo, glass, k, P.length), glass, D);  % for comparison only

% 2.4 GHz radio management: with only 3 channels, switching some 2.4 GHz
% radios off often improves quality (common in high-density design).
[on24, nOn] = manage24(S{1}(:, sel), D);

% ---------------- Channel plans and SINR ----------------
ch24 = zeros(1, k);
[ch24(on24), sinr24, best24] = channelPlan(S{1}(:, sel(on24)), D.ch24, D.noise);
[ch5,  sinr5,  best5,  srv5 ] = channelPlan(S{2}(:, sel), D.ch5,  D.noise);
[~, sinr24u, best24u] = channelPlan(S{1}(:, uni), D.ch24, D.noise);
[~, sinr5u,  best5u,  srv5u] = channelPlan(S{2}(:, uni), D.ch5,  D.noise);
[~, sinr24all] = channelPlan(S{1}(:, sel), D.ch24, D.noise);
[~, sinr5g, best5g] = channelPlan(S{2}(:, selG), D.ch5, D.noise);
[~, sinr24g] = channelPlan(S{1}(:, selG), D.ch24, D.noise);

% Free-space reference for the chosen APs (what the walls add or remove)
d = sqrt((rxXY(:,1) - candXY(sel,1).').^2 + (rxXY(:,2) - candXY(sel,2).').^2 + (P.apHeight - P.rxHeight)^2);
for b = 1:2
    fs = max(D.power(b) - (20*log10(d) + 20*log10(P.freqs(b)) - 147.55), [], 2);
    if b == 1, dFS(b) = mean(best24 - fs); else, dFS(b) = mean(best5 - fs); end %#ok<SAGROW>
end

% ---------------- Summary ----------------
load5  = accumarray(srv5,  1, [k 1]) / numel(srv5);
load5u = accumarray(srv5u, 1, [k 1]) / numel(srv5u);
out(end+1) = sprintf("Model: %g x %g x %g m curved corridor (R = %g m), %d grid points, %d candidate AP spots", ...
    P.length, P.width, P.height, P.radius, size(rxXY,1), size(candXY,1));
out(end+1) = sprintf("Capacity: %.0f people at peak -> %.0f active clients -> %d APs (%d clients/radio)", ...
    people, activeClients, kCap, D.perRadio);
out(end+1) = sprintf("Coverage alone needs %d AP(s); design uses %d dual-band APs (%d / %d dBm)", ...
    numel(selCov), k, D.power(1), D.power(2));
out(end+1) = row("Final 2.4 GHz", best24,  sinr24,  [], D);
out(end+1) = row("Final 5 GHz",   best5,   sinr5,   load5,  D);
out(end+1) = row("Even spacing 2.4 GHz", best24u, sinr24u, [], D);
out(end+1) = row("Even spacing 5 GHz",   best5u,  sinr5u,  load5u, D);
out(end+1) = sprintf("2.4 GHz radios on: %d of %d -> SINR>=25 dB on %.1f%% of corridor (all %d on: %.1f%%)", ...
    nOn, k, 100*mean(sinr24 >= 25), k, 100*mean(sinr24all >= 25));
out(end+1) = sprintf("Glass-side mounting instead: 5 GHz SINR>=25 dB %.1f%%, 2.4 GHz %.1f%% (all radios on), median 5 GHz RSSI %.1f dBm", ...
    100*mean(sinr5g >= 25), 100*mean(sinr24g >= 25), median(best5g));
for dd = [0.1 0.25 0.5]
    out(end+1) = sprintf("Sensitivity: %.2f people/m^2 -> %d APs for capacity", dd, ...
        ceil(dd*area*D.devices*D.active/D.perRadio)); %#ok<SAGROW>
end
out(end+1) = sprintf("Ray tracing vs free space (same APs): %+.1f dB at 2.4 GHz, %+.1f dB at 5 GHz", dFS(1), dFS(2));
for i = 1:k
    if ch24(i) == 0, c24 = "off"; else, c24 = "ch " + ch24(i); end
    out(end+1) = sprintf("AP%d: %.0f m along the spine, %s wall, 2.4 GHz %s, 5 GHz ch %d, serves %.0f%% of area", ...
        i, candInfo.s(sel(i)), candInfo.side(sel(i)), c24, ch5(i), 100*load5(i)); %#ok<SAGROW>
end
writelines(out, "results_summary.txt");
fprintf('%s\n', out);

% ---------------- Figures ----------------
apXY = candXY(sel, :);  apLab = "AP" + (1:k);
f = figure('Visible','off','Color','w','Position',[0 0 1200 700]);
tl = tiledlayout(2,1,'TileSpacing','compact');
lab24 = apLab + " ch" + ch24; lab24(ch24 == 0) = apLab(ch24 == 0) + " 2.4 off";
mapTile(G, rxXY, best24, apXY, lab24, sprintf('2.4 GHz (%d dBm per AP): %.1f%% of corridor \\geq %d dBm', D.power(1), 100*mean(best24 >= D.target), D.target), [-75 -35], 'Best-server RSSI (dBm)');
mapTile(G, rxXY, best5,  apXY, apLab + " ch" + ch5,  sprintf('5 GHz (%d dBm per AP): %.1f%% of corridor \\geq %d dBm', D.power(2), 100*mean(best5 >= D.target), D.target), [-75 -35], 'Best-server RSSI (dBm)');
title(tl, sprintf('Final design: %d APs on the stone wall  (blue = glass facade, black = stone wall)', k));
exportgraphics(f, "fig2_optimised_coverage.png", Resolution = 150);

f = figure('Visible','off','Color','w','Position',[0 0 1200 700]);
tl = tiledlayout(2,1,'TileSpacing','compact');
nexttile; hold on;
scatter(rxXY(:,1), rxXY(:,2), 30, srv5, 's', 'filled'); colormap(gca, lines(k));
outline(G); plot(apXY(:,1), apXY(:,2), 'kp', 'MarkerFaceColor','w','MarkerSize',16,'LineWidth',1.2);
text(apXY(:,1), apXY(:,2)+3.2, apLab, 'HorizontalAlignment','center','FontWeight','bold', ...
    'FontSize', 9, 'BackgroundColor', 'w', 'Margin', 1, 'EdgeColor', [0.3 0.3 0.3]);
axis equal tight; set(gca, 'XDir', 'reverse'); ylim([-17 9]); xlabel('x (m)'); ylabel('y (m)');
title(sprintf('5 GHz serving areas (largest cell = %.0f%% of corridor; ideal = %.0f%%)', 100*max(load5), 100/k));
mapTile(G, rxXY, sinr24, apXY, lab24, sprintf('2.4 GHz SINR after channel plan and radio management: %.0f%% of corridor \\geq 25 dB (all radios on: %.0f%%)', 100*mean(sinr24 >= 25), 100*mean(sinr24all >= 25)), [0 50], 'SINR (dB)');
title(tl, 'Load balance and interference');
exportgraphics(f, "fig3_cells_and_sinr.png", Resolution = 150);

f = figure('Visible','off','Color','w','Position',[0 0 1200 450]);
tiledlayout(1,2,'TileSpacing','compact');
nexttile; hold on;
cdfLine(best24,'-'); cdfLine(best24u,'--'); cdfLine(best5,'-'); cdfLine(best5u,'--');
xline(D.target, ':k', sprintf('%d dBm', D.target)); grid on; xlim([-90 -30]);
xlabel('Best-server RSSI (dBm)'); ylabel('Share of corridor \geq value');
legend(["2.4 GHz final ("+nOn+" radios on)","2.4 GHz all "+k+" radios on","5 GHz final","5 GHz evenly spaced"], 'Location','southwest');
title(sprintf('Signal strength (%d APs)', k));
nexttile; hold on;
cdfLine(sinr24,'-'); cdfLine(sinr24u,'--'); cdfLine(sinr5,'-'); cdfLine(sinr5u,'--');
xline(25, ':k', '25 dB'); grid on; xlim([-5 55]);
xlabel('SINR (dB)'); ylabel('Share of corridor \geq value');
legend(["2.4 GHz final ("+nOn+" radios on)","2.4 GHz all "+k+" radios on","5 GHz final","5 GHz evenly spaced"], 'Location','southwest');
title('Signal quality (SINR) with channel plan');
exportgraphics(f, "fig4_cdf_comparison.png", Resolution = 150);
save("spine_design.mat", "sel", "uni", "ch24", "ch5", "D", "k", "kCap", "selCov");
make_model_figure(parts, P, [candXY(sel,:), P.apHeight*ones(k,1)], "fig1_model.png");
disp("Figures saved: fig1_model.png, fig2_optimised_coverage.png, fig3_cells_and_sinr.png, fig4_cdf_comparison.png");

%% ================= local functions =================
function s = row(name, best, sinr, load, D)
s = sprintf("%-20s RSSI>=%d: %5.1f%% | median RSSI %5.1f dBm | median SINR %4.1f dB | SINR>=25 dB: %5.1f%%", ...
    name, D.target, 100*mean(best >= D.target), median(best), median(sinr), 100*mean(sinr >= 25));
if ~isempty(load), s = s + sprintf(" | largest cell %.0f%%", 100*max(load)); end
end

function sel = designPlacement(S, sel, pool, D)
% Local search: swap APs between candidate spots in POOL to maximise a
% score combining coverage, signal quality (SINR) and balanced cells.
improved = true;
J0 = score(S, sel, D);
while improved
    improved = false;
    for i = 1:numel(sel)
        for c = setdiff(pool(:).', sel)
            t = sel; t(i) = c; J = score(S, t, D);
            if J > J0 + 1e-6, sel = t; J0 = J; improved = true; end
        end
    end
end
sel = sort(sel);
end

function J = score(S, sel, D)
[~, sinr5, best5, srv] = channelPlan(S{2}(:, sel), D.ch5, D.noise);
[~, sinr24] = channelPlan(S{1}(:, sel), D.ch24, D.noise);
load = accumarray(srv, 1, [numel(sel) 1]) / numel(srv);
k = numel(sel);
J = 100*mean(best5 >= D.target) + 40*mean(sinr5 >= 25) + 40*mean(sinr24 >= 25) ...
    - 40*max(load) - 1000*max(0, max(load) - 1.2/k) + 0.1*mean(best5);   % keep cells within 20% of an equal share
end

function [on, nOn] = manage24(S24, D)
% Choose which 2.4 GHz radios to keep on: best share of SINR >= 25 dB
% while still meeting the coverage goal.
k = size(S24, 2); bestF = -1; on = 1:k;
for m = k:-1:max(1, ceil(k/2))
    combos = nchoosek(1:k, m);
    for r = 1:size(combos, 1)
        c = combos(r, :);
        [~, sinr, best] = channelPlan(S24(:, c), D.ch24, D.noise);
        if mean(best >= D.target) < D.goal, continue; end
        f = mean(sinr >= 25) + 0.001*m;          % tie-break: keep more radios
        if f > bestF, bestF = f; on = c; end
    end
end
nOn = numel(on);
end

function [ch, sinr, best, srv] = channelPlan(Sk, channels, noise)
% Greedy graph colouring: APs that hear each other strongly in each
% other's cells get different channels. Then compute SINR.
k = size(Sk, 2);
[best, srv] = max(Sk, [], 2);
W = zeros(k);
for i = 1:k
    for j = 1:k
        if i ~= j, W(i,j) = mean(Sk(srv == i, j) >= -82); end
    end
end
W = max(W, W.');
ch = zeros(1, k);
[~, order] = sort(sum(W, 2), 'descend');
for i = order.'
    cost = arrayfun(@(c) sum(W(i, ch == c)), channels);
    [~, m] = min(cost); ch(i) = channels(m);
end
P = 10.^(Sk/10);
I = zeros(size(best));
for n = 1:numel(best)
    co = ch == ch(srv(n)); co(srv(n)) = false;
    I(n) = sum(P(n, co));
end
sinr = best - 10*log10(I + 10^(noise/10));
end

function u = uniformPick(info, pool, k, L)
targets = ((1:k) - 0.5) * L / k; u = zeros(1, k);
for i = 1:k
    [~, j] = min(abs(info.s(pool) - targets(i))); u(i) = pool(j);
end
end

function outline(G)
plot(G.inner(:,1), G.inner(:,2), 'k-', 'LineWidth', 1.5);
plot(G.outer(:,1), G.outer(:,2), '-', 'Color', [0.2 0.5 0.9], 'LineWidth', 2.5);
end

function mapTile(G, rxXY, val, apXY, labels, ttl, lims, cbl)
nexttile; hold on;
scatter(rxXY(:,1), rxXY(:,2), 30, val, 's', 'filled');
outline(G);
plot(apXY(:,1), apXY(:,2), 'kp', 'MarkerFaceColor', 'w', 'MarkerSize', 16, 'LineWidth', 1.2);
text(apXY(:,1), apXY(:,2) + 3.2, labels, 'HorizontalAlignment', 'center', 'FontWeight', 'bold', ...
    'FontSize', 9, 'BackgroundColor', 'w', 'Margin', 1, 'EdgeColor', [0.3 0.3 0.3]);
axis equal tight; set(gca, 'XDir', 'reverse'); ylim([-17 9]); colormap(gca, turbo); clim(lims);
cb = colorbar; cb.Label.String = cbl;
title(ttl); xlabel('x (m)'); ylabel('y (m)');
end

function cdfLine(v, style)
[f, x] = ecdf(v); plot(x, 1 - f, style, 'LineWidth', 2);
end
