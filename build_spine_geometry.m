function [parts, G] = build_spine_geometry(P)
%BUILD_SPINE_GEOMETRY Curved corridor model of the UD Spine Corridor.
%   The corridor centre line is an arc of radius P.radius and length
%   P.length. Local coordinates: s (0..length) along the corridor and
%   t (-width/2..width/2) across it, with t > 0 on the outer side.

R = P.radius; L = P.length; W = P.width; H = P.height;
theta = L / R;                              % total arc angle (rad)
phi0  = pi/2 - theta/2;                     % arc centred on the +y axis
G.toXY = @(s, t) deal((R + t) .* cos(phi0 + s/R), ...
                      (R + t) .* sin(phi0 + s/R) - R);
G.P = P;

phi = linspace(phi0, phi0 + theta, P.nSegments + 1).';
rin = R - W/2;  rout = R + W/2;
inner = [rin*cos(phi),  rin*sin(phi)  - R];
outer = [rout*cos(phi), rout*sin(phi) - R];
G.inner = inner; G.outer = outer;

if P.glassSide == "outer"
    glassEdge = outer; stoneEdge = inner;
else
    glassEdge = inner; stoneEdge = outer;
end

parts = struct('V', {}, 'F', {}, 'material', {});
parts(end+1) = horizontalStrip(inner, outer, 0, P.matFloor);
parts(end+1) = horizontalStrip(inner, outer, H, P.matCeiling);
parts(end+1) = verticalStrip(glassEdge, H, P.matGlass);
parts(end+1) = verticalStrip(stoneEdge, H, P.matStone);
% End walls (where the spine meets the buildings)
parts(end+1) = verticalStrip([inner(1,:);   outer(1,:)],   H, P.matEnds);
parts(end+1) = verticalStrip([inner(end,:); outer(end,:)], H, P.matEnds);
end

function part = horizontalStrip(e1, e2, z, mat)
n = size(e1, 1);
V = [e1, z*ones(n,1); e2, z*ones(n,1)];
F = zeros(2*(n-1), 3);
for i = 1:n-1
    a = i; b = i+1; c = n+i+1; d = n+i;
    F(2*i-1,:) = [a b c];
    F(2*i,  :) = [a c d];
end
part = struct('V', V, 'F', F, 'material', mat);
end

function part = verticalStrip(edge, H, mat)
n = size(edge, 1);
V = [edge, zeros(n,1); edge, H*ones(n,1)];
F = zeros(2*(n-1), 3);
for i = 1:n-1
    a = i; b = i+1; c = n+i+1; d = n+i;
    F(2*i-1,:) = [a b c];
    F(2*i,  :) = [a c d];
end
part = struct('V', V, 'F', F, 'material', mat);
end
