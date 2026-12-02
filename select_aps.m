function sel = select_aps(Sbest, thr, goal)
%SELECT_APS Greedy minimum set of APs so that at least GOAL of the grid
%   points receive >= THR dBm from their best AP (set-cover heuristic).
%   Sbest: Nrx-by-Ncand received power (dBm).
covered = Sbest >= thr;
sel = [];
cur = false(size(Sbest, 1), 1);
while mean(cur) < goal
    gain = sum(covered & ~cur, 1);
    gain(sel) = -1;
    [g, k] = max(gain);
    if g <= 0, break; end
    sel(end+1) = k; %#ok<AGROW>
    cur = cur | covered(:, k);
end
sel = refine(Sbest, sel, thr, goal);
end

function sel = refine(S, sel, thr, goal)
% Try swapping each chosen AP for every other candidate to raise the
% coverage margin (mean of best-server RSSI) without losing coverage.
improved = true;
while improved
    improved = false;
    base = score(S, sel, thr);
    for i = 1:numel(sel)
        for k = setdiff(1:size(S,2), sel)
            trial = sel; trial(i) = k;
            sc = score(S, trial, thr);
            if sc(1) >= min(goal, base(1)) && sc(2) > base(2) + 0.05
                sel = trial; base = sc; improved = true;
            end
        end
    end
end
end

function sc = score(S, sel, thr)
best = max(S(:, sel), [], 2);
sc = [mean(best >= thr), mean(best)];
end
