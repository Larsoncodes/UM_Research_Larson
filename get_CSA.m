function CSA = get_CSA(faces, vertices, stl_info)
% function [CSA, CSA_stats] = get_CSA(faces, vertices, varargin) %get STL output
%GET_CSA Computes the max CSA from a given STL mesh (faces, vertices)
% Input: faces, vertices from STL mesh
% Output: max CSA value as scalar
%%add multi body removal
 t_full_pipeline = tic; % Start full pipeline timer
 
 %% MULTI-BODY DETECTION - Early exit if bad STL
 fprintf('🔍 Checking for multi-body STL...\n');
 
 % Quick voxelization for body detection (lower resolution for speed)
 detection_res = 40; % Lower resolution for faster detection
 
 % Create detection voxel grid
 bb_min = min(vertices, [], 1);
 bb_max = max(vertices, [], 1);
 
 xlin_detect = linspace(bb_min(1), bb_max(1), detection_res);
 ylin_detect = linspace(bb_min(2), bb_max(2), detection_res);
 zlin_detect = linspace(bb_min(3), bb_max(3), detection_res);
 
 [Yq_detect, Xq_detect, Zq_detect] = meshgrid(ylin_detect, xlin_detect, zlin_detect);
 query_points_detect = [Xq_detect(:), Yq_detect(:), Zq_detect(:)];
 
 % Fill detection volume
 in_mask_detect = inpolyhedron(faces, vertices, query_points_detect);
 binVol_detect = reshape(in_mask_detect, size(Xq_detect));
 
 % Find connected components
 conn_components = bwconncomp(binVol_detect, 26);
 num_bodies = conn_components.NumObjects;
 
 fprintf(' Found %d connected bodies\n', num_bodies);
 
 if num_bodies >= 2
 % Calculate volume of each body
 body_volumes = cellfun(@numel, conn_components.PixelIdxList);
 total_volume = sum(body_volumes);
 largest_body_volume = max(body_volumes);
 largest_body_percentage = largest_body_volume / total_volume;
 
 fprintf(' Largest body: %.1f%% of total volume\n', largest_body_percentage * 100);
 
 % Check if largest body is less than 75% of total volume
 if largest_body_percentage < 0.75
 fprintf('❌ REJECTED: Multi-body STL detected (largest body < 75%%)\n');
 fprintf(' Bodies: %d, Largest: %.1f%%, Total time: %.3f seconds\n', ...
 num_bodies, largest_body_percentage * 100, toc(t_full_pipeline));
 
 % Return null/invalid CSA value
 CSA = NaN;
 return;
 else
 fprintf('✅ Multi-body STL but largest body dominates (%.1f%% >= 75%%)\n', ...
 largest_body_percentage * 100);
 end
 else
 fprintf('✅ Single-body STL detected\n');
 end
 
 %% AUTOSET RES BASED ON MESH SIZE
 % Compute bounding box diagonal
 bb_diag = norm(bb_max - bb_min); % Diagonal in mm
 % Target voxel size (adjustable)
 target_voxel_size_mm = 1;
 % Compute voxel resolution
 res = ceil(bb_diag / target_voxel_size_mm);
 % Safety bounds
 res = max(40, min(res, 135)); % Clamp between 40 and 135
 fprintf('🧠 Auto-set RES to %d based on mesh size (%.2f mm bounding box)\n', res, bb_diag);
 % Default slice spacing
 slice_spacing = 1;
 % Run voxelization + skeletonization
 [centerline_vol, xlin, ylin, zlin] = voxelize_and_skeletonize(faces, vertices, res, slice_spacing);
 % % === DEBUG INFO === (KEEP THIS FOR NOW)
 fprintf('=== DEBUG INFO ===\n');
 fprintf('centerline_vol size: %s\n', mat2str(size(centerline_vol)));
 fprintf('centerline_vol type: %s\n', class(centerline_vol));
 fprintf('centerline_vol range: [%d, %d]\n', min(centerline_vol(:)), max(centerline_vol(:)));
 fprintf('Number of centerline points: %d\n', nnz(centerline_vol));
 fprintf('vertices range: X[%.2f, %.2f], Y[%.2f, %.2f], Z[%.2f, %.2f]\n', ...
 min(vertices(:,1)), max(vertices(:,1)), ...
 min(vertices(:,2)), max(vertices(:,2)), ...
 min(vertices(:,3)), max(vertices(:,3)));
 fprintf('Actual voxel spacings: X=%.3f, Y=%.3f, Z=%.3f mm\n', ...
 xlin(2)-xlin(1), ylin(2)-ylin(1), zlin(2)-zlin(1));
 
 % Create legacy coordinate arrays for backward compatibility with extract_centerline_graph
 % This ensures extract_centerline_graph gets the uniform spacing it expects
 xlin_legacy = linspace(min(vertices(:,1)), max(vertices(:,1)), res);
 ylin_legacy = linspace(min(vertices(:,2)), max(vertices(:,2)), res);
 zlin_legacy = linspace(min(vertices(:,3)), max(vertices(:,3)), res);
 
 fprintf('Legacy voxel spacings: X=%.3f, Y=%.3f, Z=%.3f mm\n', ...
 xlin_legacy(2)-xlin_legacy(1), ylin_legacy(2)-ylin_legacy(1), zlin_legacy(2)-zlin_legacy(1));
 % === END DEBUG ===
 %% Step 7: Extract and smooth centerline
 [x_center, y_center, z_center, ~] = extract_centerline_graph_fixed(centerline_vol, vertices, res, xlin, ylin, zlin);
 fprintf('Centerline points: %d\n', length(x_center));
 
 % Check for valid centerline
 if isempty(x_center) || length(x_center) < 3
 fprintf('❌ REJECTED: Invalid centerline (too few points)\n');
 fprintf(' Points: %d, Total time: %.3f seconds\n', length(x_center), toc(t_full_pipeline));
 CSA = NaN;
 return;
 end
 
 fprintf('Smoothing center line ...\n');
 if ~isempty(x_center)
 [x_smooth, y_smooth, z_smooth, ~] = CenterLine_smoothing(x_center, y_center, z_center, 300);
 else
 x_smooth = []; y_smooth = []; z_smooth = [];
 end
 %% Step 8: Compute CSA from smoothed centerline
 fprintf('Cutting CSA...\n');
 [~, CSA_stats] = compute_CSA_from_centerline(vertices, faces, x_smooth, y_smooth, z_smooth, ...
 'Spacing', slice_spacing);
 fprintf('Max CSA: %.2f mm^2\n', CSA_stats.max);
 fprintf('Mean CSA: %.2f mm^2\n', CSA_stats.mean);
 fprintf('Median CSA: %.2f mm^2\n', CSA_stats.median);
 fprintf('Total pipeline time: %.3f seconds.\n', toc(t_full_pipeline));
 %% Step 9: Centralized visualization %% warning - read comment
 fprintf('Creating visualization...\n');
 % Conditionally include stl_info if it exists
 if exist('stl_info', 'var') && isstruct(stl_info)
 stlinfo_arg = {'STLInfo', stl_info};
 else
 stlinfo_arg = {}; % Don't pass anything if stl_info is undefined
 end
 visualize_centerline_analysis(vertices, faces, x_center, y_center, z_center, ...
 x_smooth, y_smooth, z_smooth, CSA_stats, ...
 'ShowSlice', 'max', ...
 'MeshAlpha', 0.2, ...
 'ShowRaw', true, ...
 'Title', 'STL Mesh with Centerline Analysis', ...
 stlinfo_arg{:});
 fprintf('[RES %d] Slices: %d | Max CSA: %.2f mm² | Max Index: %d\n', ...
 res, length(CSA_stats.CSA_slices), CSA_stats.max, CSA_stats.max_index);
 CSA = CSA_stats.max; % Return value for data sheet
end
