function P = spine_params()
%SPINE_PARAMS Geometry and radio parameters for the UD Spine Corridor study.
%   Placeholder values until on-site measurements are available.

% --- Geometry (metres) ---
P.length     = 120;   % corridor length measured along its centre line
P.width      = 10;    % glass facade to stone wall
P.height     = 9;     % floor to ceiling (double-height spine)
P.radius     = 150;   % radius of curvature of the centre line
P.nSegments  = 40;    % facets used to approximate the curve
P.glassSide  = "outer";  % glass facade on the outer (convex) side of the curve

% --- Materials (names must match the Site Viewer catalogue) ---
P.matGlass   = "glass";
P.matStone   = "concrete";       % stone cladding over concrete
P.matFloor   = "concrete";
P.matCeiling = "ceiling-board";
P.matEnds    = "concrete";

% --- Radio ---
P.freqs      = [2.437e9 5.5e9];  % WiFi channel 6 and channel 100
P.bandNames  = ["2.4 GHz" "5 GHz"];
P.txPower_dBm = [17 20];         % typical enterprise AP conducted power
P.apHeight   = 3.2;              % wall/column-mounted AP height
P.rxHeight   = 1.2;              % handheld device height
P.gridStep   = 1.0;              % receiver grid spacing
P.maxReflections = 3;

% --- Coverage targets ---
P.targetRSSI = -67;   % dBm, typical enterprise target for voice/video
P.minRSSI    = -75;   % dBm, minimum for basic data
end
