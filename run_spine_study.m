%% UD Spine Corridor - WiFi coverage planning with 3-D ray tracing
%  Step 1: build the corridor model and ray-trace every candidate AP.
%  Step 2 (analyze_spine_study.m): choose AP positions, channels, plots.
clear; close all;
P = spine_params();
P.candSpacing = 8;                       % candidate AP spacing along each wall (m)

[parts, G] = build_spine_geometry(P);
writeGLTF("spine_corridor.gltf", parts);

% --- Figure 1: 3-D model coloured by material ---
f1 = figure('Color','w','Position',[100 100 900 450]);
cols = containers.Map({'glass','concrete','ceiling-board'}, ...
    {[0.45 0.7 0.95], [0.72 0.70 0.66], [0.95 0.95 0.95]});
hold on;
for k = 1:numel(parts)
    if parts(k).material == "ceiling-board", continue; end   % keep the inside visible
    a = 1; if parts(k).material == "glass", a = 0.45; end
    trisurf(parts(k).F, parts(k).V(:,1), parts(k).V(:,2), parts(k).V(:,3), ...
        'FaceColor', cols(char(parts(k).material)), 'FaceAlpha', a, 'EdgeColor', 'none');
end
axis equal; view(-30, 35); grid on; xlabel('x (m)'); ylabel('y (m)'); zlabel('z (m)');
title(sprintf('UD Spine Corridor model: %g m long, %g m wide, %g m high (ceiling hidden)', ...
    P.length, P.width, P.height));
camlight; lighting gouraud;
exportgraphics(f1, "fig1_model.png", Resolution = 150);

% --- Ray tracing ---
viewer = siteviewer(SceneModel = "spine_corridor.gltf");
disp(viewer.Materials)
[S, rxXY, candXY, candInfo] = compute_rssi_maps(P, G, viewer);
save("spine_results.mat", "S", "rxXY", "candXY", "candInfo", "P");
disp("Ray tracing done - now run analyze_spine_study");
