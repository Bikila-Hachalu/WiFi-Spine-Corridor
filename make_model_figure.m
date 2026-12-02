function make_model_figure(parts, P, apXYZ, fname)
%MAKE_MODEL_FIGURE 3-D view of the corridor model with the AP positions.
f = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 1100 520]);
hold on;
col.glass = [0.45 0.70 0.95]; col.concrete = [0.78 0.76 0.72];
for k = 1:numel(parts)
    m = char(parts(k).material);
    if strcmp(m, 'ceiling-board'), continue; end          % hide ceiling to see inside
    V = parts(k).V;
    if strcmp(m, 'glass')
        c = col.glass; a = 0.35;
    else
        c = col.concrete; a = 1;
        if all(V(:,3) == 0), c = [0.88 0.87 0.85]; end     % floor slightly lighter
    end
    trisurf(parts(k).F, V(:,1), V(:,2), V(:,3), 'FaceColor', c, 'FaceAlpha', a, ...
        'EdgeColor', 'none');
end
plot3(apXYZ(:,1), apXYZ(:,2), apXYZ(:,3), 'rp', 'MarkerFaceColor', 'r', 'MarkerSize', 14);
text(apXYZ(:,1), apXYZ(:,2), apXYZ(:,3) + 2, "AP" + (1:size(apXYZ,1)).', ...
    'Color', 'r', 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
axis equal; view(180, 38); grid on;
xlabel('x (m)'); ylabel('y (m)'); zlabel('z (m)');
camlight headlight; lighting gouraud; material dull;
title(sprintf(['UD Spine Corridor ray-tracing model: %g m long, %g m wide, %g m high ', ...
    '(glass facade translucent, ceiling hidden, red stars = APs)'], P.length, P.width, P.height));
exportgraphics(f, fname, Resolution = 150);
close(f);
end
