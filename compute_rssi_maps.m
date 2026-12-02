function [S, rxXY, candXY, candInfo] = compute_rssi_maps(P, G, viewer)
%COMPUTE_RSSI_MAPS Ray-traced received power from every candidate AP.
%   S{b} is an Nrx-by-Ncand matrix of received power (dBm) in band b.

% Receiver grid across the corridor at handheld height
s = (P.gridStep/2):P.gridStep:(P.length - P.gridStep/2);
t = (-P.width/2 + 0.5):P.gridStep:(P.width/2 - 0.5);
[SS, TT] = meshgrid(s, t);
[rx, ry] = G.toXY(SS(:), TT(:));
rxXY = [rx, ry];
rxs = rxsite("cartesian", AntennaPosition = [rx.'; ry.'; P.rxHeight*ones(1, numel(rx))]);

% Candidate AP positions: both side walls, every P.candSpacing metres
sc = (P.candSpacing/2):P.candSpacing:P.length;
tw = P.width/2 - 0.3;                      % 0.3 m off the wall
candS = [sc, sc]; candT = [-tw*ones(size(sc)), tw*ones(size(sc))];
[cx, cy] = G.toXY(candS(:), candT(:));
candXY = [cx, cy];
candInfo = table(candS(:), candT(:), 'VariableNames', {'s', 't'});
candInfo.side = repmat("stone", numel(cx), 1);
if P.glassSide == "outer"
    candInfo.side(candT(:) > 0) = "glass";
else
    candInfo.side(candT(:) < 0) = "glass";
end

pm = propagationModel("raytracing", CoordinateSystem = "cartesian", ...
    Method = "sbr", MaxNumReflections = P.maxReflections, MaxNumDiffractions = 0);

S = cell(1, numel(P.freqs));
for b = 1:numel(P.freqs)
    txs = txsite("cartesian", ...
        AntennaPosition = [cx.'; cy.'; P.apHeight*ones(1, numel(cx))], ...
        TransmitterFrequency = P.freqs(b), ...
        TransmitterPower = 10.^((P.txPower_dBm(b) - 30)/10));
    tic;
    ss = sigstrength(rxs, txs, pm, Map = viewer);
    if size(ss, 1) ~= numel(rxs), ss = ss.'; end   % make it Nrx-by-Ncand
    ss(~isfinite(ss)) = -150;                      % no path found
    S{b} = ss;
    fprintf('%s: %d APs x %d points ray-traced in %.1f s\n', ...
        P.bandNames(b), numel(txs), numel(rxs), toc);
end
end
