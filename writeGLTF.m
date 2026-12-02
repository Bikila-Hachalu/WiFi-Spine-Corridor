function writeGLTF(filename, parts)
%WRITEGLTF Write triangle meshes to a self-contained glTF 2.0 file.
%   parts is a struct array with fields:
%     V        - N-by-3 vertices in MATLAB scene coordinates (x, y, z-up), metres
%     F        - M-by-3 triangle indices (1-based)
%     material - material name (e.g. "glass", "concrete"); Site Viewer
%                matches this name to its ray-tracing material catalogue.
%   glTF is Y-up, so (x, y, z) is stored as (x, z, -y).

bin = uint8([]);
bufferViews = {}; accessors = {}; meshes = {}; materials = {}; nodes = {};
matNames = unique(string({parts.material}), 'stable');
for k = 1:numel(matNames)
    materials{end+1} = struct('name', char(matNames(k)), ...
        'pbrMetallicRoughness', struct('baseColorFactor', materialColor(matNames(k)), ...
        'metallicFactor', 0, 'roughnessFactor', 1), 'doubleSided', true); %#ok<AGROW>
end
for p = 1:numel(parts)
    V = parts(p).V; F = parts(p).F;
    Vg = single([V(:,1), V(:,3), -V(:,2)]);
    posBytes = typecast(reshape(Vg.', [], 1), 'uint8');
    idxBytes = typecast(uint32(reshape((F-1).', [], 1)), 'uint8');
    % positions
    bufferViews{end+1} = struct('buffer', 0, 'byteOffset', numel(bin), ...
        'byteLength', numel(posBytes), 'target', 34962); %#ok<AGROW>
    bin = [bin; posBytes(:)]; %#ok<AGROW>
    accessors{end+1} = struct('bufferView', numel(bufferViews)-1, 'componentType', 5126, ...
        'count', size(Vg,1), 'type', 'VEC3', 'min', double(min(Vg,[],1)), 'max', double(max(Vg,[],1))); %#ok<AGROW>
    posAcc = numel(accessors)-1;
    % indices
    bufferViews{end+1} = struct('buffer', 0, 'byteOffset', numel(bin), ...
        'byteLength', numel(idxBytes), 'target', 34963); %#ok<AGROW>
    bin = [bin; idxBytes(:)]; %#ok<AGROW>
    accessors{end+1} = struct('bufferView', numel(bufferViews)-1, 'componentType', 5125, ...
        'count', numel(F), 'type', 'SCALAR'); %#ok<AGROW>
    idxAcc = numel(accessors)-1;
    matIdx = find(matNames == string(parts(p).material)) - 1;
    prim = struct('attributes', struct('POSITION', posAcc), 'indices', idxAcc, ...
        'material', matIdx, 'mode', 4);
    meshes{end+1} = struct('name', sprintf('part%d_%s', p, parts(p).material), 'primitives', {{prim}}); %#ok<AGROW>
    nodes{end+1} = struct('mesh', numel(meshes)-1, 'name', meshes{end}.name); %#ok<AGROW>
end
gltf.asset = struct('version', '2.0', 'generator', 'writeGLTF (MATLAB)');
gltf.scene = 0;
gltf.scenes = {struct('nodes', 0:numel(nodes)-1)};
gltf.nodes = nodes; gltf.meshes = meshes; gltf.materials = materials;
gltf.accessors = accessors; gltf.bufferViews = bufferViews;
gltf.buffers = {struct('byteLength', numel(bin), ...
    'uri', ['data:application/octet-stream;base64,' matlab.net.base64encode(bin)])};
fid = fopen(filename, 'w'); fwrite(fid, jsonencode(gltf), 'char'); fclose(fid);
end

function c = materialColor(name)
switch char(name)
    case 'glass',         c = [0.55 0.75 0.90 1];
    case 'concrete',      c = [0.75 0.73 0.70 1];
    case 'ceiling-board', c = [0.95 0.95 0.95 1];
    otherwise,            c = [0.80 0.80 0.80 1];
end
end
