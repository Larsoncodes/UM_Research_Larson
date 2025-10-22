function [x_center, y_center, z_center, centerline_voxels] = extract_centerline_graph_fixed(centerline_vol, vertices, res, xlin, ylin, zlin)
%EXTRACT_CENTERLINE_GRAPH_FIXED Extracts centerline using actual coordinate arrays
% This version uses the actual coordinate arrays from voxelization instead of
% recreating them, which fixes coordinate system mismatches
% Inputs:
% - centerline_vol: binary 3D volume (after Skeleton3D)
% - vertices: Nx3 STL mesh points (used for reference)
% - res: voxel resolution used when creating the skeleton
% - xlin, ylin, zlin: actual coordinate arrays from voxelization
%
% Outputs:
% - x_center, y_center, z_center: centerline coordinates in world space
% - centerline_voxels: [Nx3] voxel coordinate list of the path
 %% USER-TUNABLE PARAMETERS
 z_round_precision = 4; % Precision to round Z-values (e.g., 3 = 0.001)
 aggregation_method = 'mean'; % Options: 'mean', 'median', 'first', 'center'
 max_angle_deg = 15; % Maximum angle (in degrees) between segments before pruning
 %% Step 1: Use raw skeleton volume directly
 pruned_skel = centerline_vol;
 %% Step 2: Find endpoints of the skeleton
 endpoints = bwmorph3(pruned_skel, 'endpoints');
 [y_end, x_end, z_end] = ind2sub(size(endpoints), find(endpoints));
 endpoint_coords = [x_end, y_end, z_end];
 %% Step 3: Find the longest geodesic path between endpoint pairs
 max_distance = 0;
 best_path = [];
 for i = 1:size(endpoint_coords,1)
 for j = i+1:size(endpoint_coords,1)
 source = false(size(pruned_skel));
 target = false(size(pruned_skel));
 source(endpoint_coords(i,2), endpoint_coords(i,1), endpoint_coords(i,3)) = true;
 target(endpoint_coords(j,2), endpoint_coords(j,1), endpoint_coords(j,3)) = true;
 D = bwdistgeodesic(pruned_skel, source, 'quasi-euclidean');
 P = bwdistgeodesic(pruned_skel, target, 'quasi-euclidean');
 totalDist = D + P;
 pathMask = (abs(totalDist - min(totalDist(:))) < 1e-3); % allow small tolerance
 if any(pathMask(:))
 path_len = sum(pathMask(:));
 if path_len > max_distance
 max_distance = path_len;
 best_path = pathMask;
 end
 end
 end
 end
 %% Step 4: Extract voxel indices of the longest centerline
 if isempty(best_path)
 warning('No centerline path found.');
 x_center = [];
 y_center = [];
 z_center = [];
 centerline_voxels = [];
 return;
 end
 inds = find(best_path);
 [y, x, z] = ind2sub(size(best_path), inds);
 centerline_voxels = [x, y, z];
 %% Step 5: Convert to world coordinates using ACTUAL coordinate arrays
 % Fix coordinate system - ind2sub returns [row, col, depth] = [y, x, z] for meshgrid
 % But we stored centerline_voxels as [x, y, z], so we need to swap the interpretation
 
 % Calculate actual voxel spacings from the coordinate arrays
 x_spacing = xlin(2) - xlin(1);
 y_spacing = ylin(2) - ylin(1);
 z_spacing = zlin(2) - zlin(1);
 
 % Convert voxel indices to world coordinates
 % NOTE: Due to meshgrid convention, ind2sub returns [y, x, z] but we stored as [x, y, z]
 % So centerline_voxels(:,1) are actually Y-indices and centerline_voxels(:,2) are X-indices
 x_center = xlin(1) + (centerline_voxels(:,2) - 1) * x_spacing; % Use column 2 for X
 y_center = ylin(1) + (centerline_voxels(:,1) - 1) * y_spacing; % Use column 1 for Y
 z_center = zlin(1) + (centerline_voxels(:,3) - 1) * z_spacing; % Use column 3 for Z
% %=== DEBUG COORDINATE CONVERSION ===
% fprintf('=== COORDINATE CONVERSION DEBUG ===\n');
% fprintf('xlin range: [%.3f, %.3f], length: %d\n', xlin(1), xlin(end), length(xlin));
% fprintf('ylin range: [%.3f, %.3f], length: %d\n', ylin(1), ylin(end), length(ylin));
% fprintf('zlin range: [%.3f, %.3f], length: %d\n', zlin(1), zlin(end), length(zlin));
% fprintf('centerline_voxels range: X[%d, %d], Y[%d, %d], Z[%d, %d]\n', ...
% min(centerline_voxels(:,1)), max(centerline_voxels(:,1)), ...
% min(centerline_voxels(:,2)), max(centerline_voxels(:,2)), ...
% min(centerline_voxels(:,3)), max(centerline_voxels(:,3)));
% fprintf('Spacings: X=%.3f, Y=%.3f, Z=%.3f\n', x_spacing, y_spacing, z_spacing);
% fprintf('First few world coordinates:\n');
%for i = 1:min(3, length(x_center))
 % fprintf(' Voxel[%d,%d,%d] -> World[%.3f,%.3f,%.3f]\n', ...
 % centerline_voxels(i,1), centerline_voxels(i,2), centerline_voxels(i,3), ...
% x_center(i), y_center(i), z_center(i));
%
 %% Step 6: Denoise zig-zagging in the centerline
 coords = [x_center(:), y_center(:), z_center(:)];
 % Round Z to reduce float noise and sort
 coords(:,3) = round(coords(:,3), z_round_precision);
 [~, sortIdx] = sort(coords(:,3));
 coords = coords(sortIdx, :);
 % Remove duplicates at the same Z level
 [uniqueZ, ~, idxZ] = unique(coords(:,3));
 filtered = zeros(length(uniqueZ), 3);
 for k = 1:length(uniqueZ)
 pts = coords(idxZ == k, 1:2);
 switch aggregation_method
 case 'mean'
 avgXY = mean(pts, 1);
 case 'median'
 avgXY = median(pts, 1);
 case 'first'
 avgXY = pts(1,:);
 case 'center'
 avgXY = (min(pts,[],1) + max(pts,[],1))/2;
 otherwise
 error('Invalid aggregation method: %s', aggregation_method);
 end
 filtered(k, :) = [avgXY, uniqueZ(k)];
 end
 %% Step 7: Remove angular outliers to reduce zig-zag
 keep_idx = true(size(filtered,1),1); % logical index to keep all initially
 for i = 2:size(filtered,1)-1
 a = filtered(i,:) - filtered(i-1,:);
 b = filtered(i+1,:) - filtered(i,:);
 if norm(a) > 0 && norm(b) > 0
 cos_theta = dot(a,b)/(norm(a)*norm(b));
 angle_deg = acosd(min(max(cos_theta,-1),1));
 % Flag point if angle is too sharp
 if angle_deg > max_angle_deg
 keep_idx(i) = false;
 end
 end
 end
 % Safeguard to avoid removing everything
 if length(keep_idx) ~= size(filtered,1)
 warning('Indexing mismatch: skipping zig-zag pruning');
 elseif sum(keep_idx) < 5
 warning('Too many centerline points pruned. Using original.');
 else
 filtered = filtered(keep_idx,:); % apply filtering
 end
 % Final output assignment
 x_center = filtered(:,1);
 y_center = filtered(:,2);
 z_center = filtered(:,3);
end
