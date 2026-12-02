%% UD Spine Corridor: WiFi Coverage and Capacity Planning with 3-D Ray Tracing
% *Bikila Hachalu Bekele* - B.Sc. Electrical Engineering (Communication
% Engineering), University of Dubai - December 2026
%
% Independent project. Tools: MATLAB R2026b, Communications Toolbox
% (shooting-and-bouncing-rays ray tracing, Site Viewer).

%% 1. Objective
% Design the WiFi network for the University of Dubai Spine Corridor, a
% long, curved, double-height walkway with a full-height glass facade on
% one side and stone-clad walls on the other. The design must answer the
% questions an enterprise WiFi integrator answers for a client:
%
% * How many access points (APs) are needed, and why?
% * Where should they be mounted?
% * Which channels should each AP use on 2.4 GHz and 5 GHz?
% * What signal strength and signal quality will users get?

%% 2. Model and assumptions
% * *Geometry:* curved corridor, 120 m long (centre line), 10 m wide, 9 m
%   high, radius of curvature 150 m. These are first estimates and will be
%   replaced with on-site measurements.
% * *Materials (ITU-R P.2040 values in MATLAB):* glass facade, concrete
%   for the stone wall, floor and end walls, ceiling board for the ceiling.
%   The model is exported as a glTF file whose material names MATLAB
%   matches to its ray-tracing material catalogue.
% * *Radio:* dual-band APs, 11 dBm on 2.4 GHz (channel 6 for tracing) and
%   17 dBm on 5 GHz (channel 100), mounted at 3.2 m; devices at 1.2 m.
% * *Ray tracing:* shooting and bouncing rays, up to 3 reflections, 1 m
%   receiver grid (1,200 points), 30 candidate AP spots (every 8 m on both
%   walls). Results are averaged over 1.5 m to remove single-frequency
%   fading, as a site survey would.
% * *Targets:* best-server RSSI of at least -67 dBm (voice/video grade) on
%   95% of the corridor, and SINR of at least 25 dB.
% * *Capacity:* 0.25 people per m^2 at class change, 1.5 devices per
%   person, 30% active at once, 35 active clients per 5 GHz radio.

%% 3. Method
% # Build the curved corridor as triangle meshes and write a glTF scene
%   with named materials.
% # Ray-trace every candidate AP to every grid point in both bands.
% # Find the minimum AP count for coverage, then the count for capacity;
%   the design uses the larger.
% # Place the APs by local search (swapping candidate spots) to maximise a
%   score of coverage, SINR on both bands and balanced cell sizes.
% # Assign channels by graph colouring (APs that hear each other strongly
%   get different channels), then compute SINR including co-channel
%   interference and a -94 dBm noise floor.
% # On 2.4 GHz (only 3 non-overlapping channels), test switching radios
%   off and keep the set that gives the best SINR without losing coverage.
% # Compare with an evenly spaced layout, glass-side mounting and free
%   space.

%% 4. Results
analyze_spine_study

%%
% <<fig1_model.png>>
%
% *Figure 1.* Ray-tracing model and final AP positions.
%
% <<fig2_optimised_coverage.png>>
%
% *Figure 2.* Best-server signal strength on both bands with the channel plan.
%
% <<fig3_cells_and_sinr.png>>
%
% *Figure 3.* Serving area of each AP (load balance) and 2.4 GHz SINR
% after the channel plan and radio management.
%
% <<fig4_cdf_comparison.png>>
%
% *Figure 4.* Signal strength and SINR of the final design compared with
% the same layout with every 2.4 GHz radio on.

%% 5. Key findings
fprintf('1. Capacity, not coverage, sets the AP count: one AP covers the corridor, but %d are needed\n   for %.0f simultaneously active clients at peak.\n', k, activeClients);
if isequal(sort(sel), sort(uni))
    fprintf('2. The best positions are evenly spaced on the stone wall (%s m along the spine).\n', strjoin(string(round(candInfo.s(sel).')), ', '));
else
    fprintf('2. Best positions on the stone wall: %s m along the spine.\n', strjoin(string(round(candInfo.s(sel).')), ', '));
end
fprintf('3. Switching %d of %d 2.4 GHz radios off raises the share of the corridor with SINR >= 25 dB\n   from %.1f%% to %.1f%%, while %.1f%% still meets -67 dBm.\n', k - nOn, k, 100*mean(sinr24all >= 25), 100*mean(sinr24 >= 25), 100*mean(best24 >= D.target));
fprintf('4. Mounting on the stone wall beats the glass facade on 2.4 GHz (%.1f%% vs %.1f%% with SINR >= 25 dB,\n   all radios on) and is easier to cable.\n', 100*mean(sinr24all >= 25), 100*mean(sinr24g >= 25));
fprintf('5. Reflections from the glass, stone and floor change the average signal by %+.1f dB (2.4 GHz)\n   and %+.1f dB (5 GHz) compared with free space.\n', dFS(1), dFS(2));
fprintf('6. If peak density doubles to 0.5 people/m^2, the design needs %d APs.\n', ceil(0.5*area*D.devices*D.active/D.perRadio));

%% 6. Limitations and next steps
% * The corridor dimensions are estimates. The next step is to measure the
%   length, width, height and curvature on site and rerun the model.
% * *Validation:* measure RSSI with a WiFi analyser app at 10-15 marked
%   spots next to the existing APs and compare with the simulation.
% * Real APs have directional antenna patterns, and people in the corridor
%   absorb signal (2-4 dB at 5 GHz). Both can be added to the model.
% * The capacity estimate uses assumed occupancy; door counts or WiFi
%   controller logs would make it accurate.
% * The single-floor model ignores signal leaking in from neighbouring
%   buildings, which can add interference on 2.4 GHz.
