function [centerline_vol, xlin, ylin, zlin] = voxelize_and_skeletonize(faces, vertices, res, slice_spacing)
%VOXELIZE_AND_SKELETONIZE Converts STL mesh to centerline skeleton volume
%
% Inputs:
% - faces, vertices: STL mesh
% - res: voxel grid resolution (default = 135)
% - slice_spacing: slice spacing (default = 1 voxel)
%
% Outputs:
% - centerline_vol: binary 3D volume containing the skeleton path
% - xlin, ylin, zlin: coordinate arrays for proper world coordinate conversion
if nargin < 3 || isempty(res), res = 40; end
if nargin < 4 || isempty(slice_spacing), slice_spacing = 1; end
fprintf('[Voxelizing @ RES %d]...\n', res);
%% Step 1: Define voxel grid with proper coordinate handling
range_x = max(vertices(:,1)) - min(vertices(:,1));
range_y = max(vertices(:,2)) - min(vertices(:,2));
range_z = max(vertices(:,3)) - min(vertices(:,3));
% Store bounding box for later coordinate conversion
bbox_min = min(vertices, [], 1); % [x_min, y_min, z_min]
bbox_max = max(vertices, [], 1); % [x_max, y_max, z_max]
% Determine voxel grid strategy - ALWAYS use uniform spacing for downstream compatibility
if res >= 60
 % High resolution: use smaller uniform voxels based on smallest dimension
 % This maintains uniform spacing while being more efficient for elongated objects
 min_range = min([range_x, range_y, range_z]);
 target_voxel_size = min_range / (res * 0.3); % Scale factor to prevent over-discretization
 
 % Calculate uniform voxel count for each axis
 x_voxels = max(10, ceil(range_x / target_voxel_size));
 y_voxels = max(10, ceil(range_y / target_voxel_size));
 z_voxels = max(10, ceil(range_z / target_voxel_size));
 
 % Create coordinate arrays with UNIFORM spacing
 xlin = linspace(bbox_min(1), bbox_max(1), x_voxels);
 ylin = linspace(bbox_min(2), bbox_max(2), y_voxels);
 zlin = linspace(bbox_min(3), bbox_max(3), z_voxels);
 
 fprintf('🔵 High-res uniform grid: %dx%dx%d voxels\n', x_voxels, y_voxels, z_voxels);
else
 % Standard resolution: uniform divisions
 xlin = linspace(bbox_min(1), bbox_max(1), res);
 ylin = linspace(bbox_min(2), bbox_max(2), res);
 zlin = linspace(bbox_min(3), bbox_max(3), res);
 
 fprintf('🟡 Standard uniform grid: %dx%dx%d voxels\n', res, res, res);
end
% Calculate actual voxel spacings (should be uniform within each axis)
x_spacing = (bbox_max(1) - bbox_min(1)) / (length(xlin) - 1);
y_spacing = (bbox_max(2) - bbox_min(2)) / (length(ylin) - 1);
z_spacing = (bbox_max(3) - bbox_min(3)) / (length(zlin) - 1);
fprintf('Voxel spacings: X=%.3f, Y=%.3f, Z=%.3f mm\n', x_spacing, y_spacing, z_spacing);
% Create meshgrid (note: meshgrid returns [Y,X,Z] ordering)
[Yq, Xq, Zq] = meshgrid(ylin, xlin, zlin);
query_points = [Xq(:), Yq(:), Zq(:)]; % Convert to [X,Y,Z] for inpolyhedron
fprintf('Build Vox for skel...\n');
%% Step 2: Fill binary mask
in_mask = inpolyhedron(faces, vertices, query_points);
binVol = reshape(in_mask, size(Xq)); % Shape: [length(xlin), length(ylin), length(zlin)]
fprintf(' ✓ Volume filled (%d voxels)\n', nnz(binVol));
%% Step 3: Apply median filtering to clean up noisy binVol
binVol = medfilt3(binVol, [5 5 5]); % Back to [5 5 5] for better results
%% Step 4: Skeletonize using GPU-accelerated 3D thinning
skel = Skeleton3D_gpu(binVol);
fprintf(' ✓ Skeleton built (%d points)\n', nnz(skel));
%% Step 5: Keep the largest connected component (longest path)
conn = bwconncomp(skel, 26);
centerline_vol = find_longest_skeleton_path(skel);
% Step 6: Diagnostic plot with corrected coordinate transformation
figure;
hold on;
title('✅ Voxel + Skeleton Check');
xlabel('X (mm)'); ylabel('Y (mm)'); zlabel('Z (mm)');
axis equal; view(3); grid on;
% Function to convert voxel indices to world coordinates
voxel_to_world = @(i, j, k) [bbox_min(1) + (i-1) * x_spacing, ...
 bbox_min(2) + (j-1) * y_spacing, ...
 bbox_min(3) + (k-1) * z_spacing];
% Plot all skeleton fragments with different colors
num_components = length(conn.PixelIdxList);
colors = lines(num_components);
for i = 1:conn.NumObjects
 frag = false(size(skel));
 frag(conn.PixelIdxList{i}) = true;
 [idx_i, idx_j, idx_k] = ind2sub(size(frag), find(frag));
 % Convert to world coordinates
 world_coords = voxel_to_world(idx_i, idx_j, idx_k);
 scatter3(world_coords(:,1), world_coords(:,2), world_coords(:,3), ...
 10, colors(i,:), 'filled');
end
% STL mesh
patch('Faces', faces, 'Vertices', vertices, ...
 'FaceColor', [0.2 0.2 0.2], 'FaceAlpha', 0.15, 'EdgeColor', 'none');
% Voxel surface (need to adjust coordinates for isosurface)
try
 % Create coordinate arrays for isosurface
 [Xiso, Yiso, Ziso] = meshgrid(xlin, ylin, zlin);
 % Note: binVol needs to be permuted to match isosurface coordinate convention
 binVol_iso = permute(binVol, [2, 1, 3]); % Convert from [X,Y,Z] to [Y,X,Z]
 fv_vol = isosurface(Xiso, Yiso, Ziso, binVol_iso, 0.5);
 patch(fv_vol, 'FaceColor', [0.1 0.4 0.1], ...
 'EdgeColor', 'none', 'FaceAlpha', 0.2);
catch
 warning('⚠️ isosurface failed — possibly empty or malformed binVol');
end
% Full skeleton (before path extraction)
all_points = find(skel);
[idx_i, idx_j, idx_k] = ind2sub(size(skel), all_points);
world_coords_all = voxel_to_world(idx_i, idx_j, idx_k);
scatter3(world_coords_all(:,1), world_coords_all(:,2), world_coords_all(:,3), ...
 4, 'g', 'filled'); % green
% Longest path skeleton
[idx_i, idx_j, idx_k] = ind2sub(size(centerline_vol), find(centerline_vol));
world_coords_path = voxel_to_world(idx_i, idx_j, idx_k);
scatter3(world_coords_path(:,1), world_coords_path(:,2), world_coords_path(:,3), ...
 12, [1 0 0], 'filled'); % bright red
% Find and plot endpoints
endpoints = bwmorph3(skel, 'endpoints');
[idx_i, idx_j, idx_k] = ind2sub(size(endpoints), find(endpoints));
if ~isempty(idx_i)
 world_coords_ends = voxel_to_world(idx_i, idx_j, idx_k);
 scatter3(world_coords_ends(:,1), world_coords_ends(:,2), world_coords_ends(:,3), ...
 50, 'm', 'filled'); % Magenta = endpoints
end
legend({'Skeleton Fragments', 'STL Mesh', 'Voxel Volume Surface', ...
 'All Skeleton Points', 'Longest Path', 'Endpoints'});
lighting gouraud;
camlight;
fprintf(' ✓ Visualization complete\n');
end
