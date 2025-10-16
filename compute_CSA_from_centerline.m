Compute CSA (compute_CSA_from_centerline.m)
function [CSA_slices, CSA_stats] = compute_CSA_from_centerline(vertices, faces, x_smooth, y_smooth, z_smooth, varargin)
%COMPUTE_CSA_FROM_CENTERLINE Slice STL mesh at fixed 1mm intervals along smoothed centerline
% Inputs:
% - vertices, faces: STL mesh
% - x_smooth, y_smooth, z_smooth: centerline coordinates
% - Optional Name-Value pairs:
% * 'Spacing' : mm between slices (default: 1 mm)
% * 'MinLengthForTrimming' : minimum length (mm) before trimming is applied (default: 50 mm)
% * 'TrimPercentage' : percentage to trim from each end (default: 0.15 = 15%)
% * 'ExtensionPercentage' : percentage to extend short centerlines (default: 0.10 = 10%)
% - start and end inx for trimming
% Outputs:
% - CSA_slices : vector of CSA values
% - CSA_stats : struct with max, mean, and median
%% Parse input parameters
p = inputParser;
addParameter(p, 'Spacing', .75); % spacing in mm
addParameter(p, 'MinLengthForTrimming', 50); % minimum length before trimming kicks in
addParameter(p, 'TrimPercentage', 0.15); % percentage to trim from each end (15%)
addParameter(p, 'ExtensionPercentage', 0.10); % percentage to extend short centerlines (10%)
parse(p, varargin{:});
slice_spacing = p.Results.Spacing;
min_length_for_trimming = p.Results.MinLengthForTrimming;
trim_percentage = p.Results.TrimPercentage;
extension_percentage = p.Results.ExtensionPercentage;
%% Convert smoothed centerline into Nx3 array
center_pts = [x_smooth(:), y_smooth(:), z_smooth(:)];
%% Compute cumulative arc length
diffs = diff(center_pts, 1, 1);
seg_lengths = sqrt(sum(diffs.^2, 2));
arc_lengths = [0; cumsum(seg_lengths)];
total_length = arc_lengths(end);
%% Extend short centerlines linearly
if total_length < min_length_for_trimming
 % Calculate extension length
 extension_length = total_length * extension_percentage;
 
 % Get direction vectors at both ends
 start_direction = center_pts(2,:) - center_pts(1,:);
 start_direction = start_direction / norm(start_direction); % normalize
 
 end_direction = center_pts(end,:) - center_pts(end-1,:);
 end_direction = end_direction / norm(end_direction); % normalize
 
 % Calculate number of extension points (at 1mm spacing)
 n_extend_points = ceil(extension_length / slice_spacing);
 
 % Create extension points
 start_extensions = zeros(n_extend_points, 3);
 end_extensions = zeros(n_extend_points, 3);
 
 for i = 1:n_extend_points
 % Extend backward from start
 start_extensions(i,:) = center_pts(1,:) - start_direction * (i * slice_spacing);
 % Extend forward from end
 end_extensions(i,:) = center_pts(end,:) + end_direction * (i * slice_spacing);
 end
 
 % Combine: extensions + original + extensions
 center_pts = [flipud(start_extensions); center_pts; end_extensions];
 
 % Recalculate arc lengths for extended centerline
 diffs = diff(center_pts, 1, 1);
 seg_lengths = sqrt(sum(diffs.^2, 2));
 arc_lengths = [0; cumsum(seg_lengths)];
 total_length = arc_lengths(end);
 
 fprintf('📏 Short centerline extended by %.1f%% (%.1f mm -> %.1f mm)\n', ...
 extension_percentage * 100, ...
 total_length - 2*extension_length, total_length);
 fprintf(' Added %d points at each end\n', n_extend_points);
end
%% Interpolate at uniform spacing (every 1 mm)
slice_positions = 0:slice_spacing:total_length;
xq = interp1(arc_lengths, center_pts(:,1), slice_positions, 'linear', 'extrap');
yq = interp1(arc_lengths, center_pts(:,2), slice_positions, 'linear', 'extrap');
zq = interp1(arc_lengths, center_pts(:,3), slice_positions, 'linear', 'extrap');
interp_pts = [xq(:), yq(:), zq(:)];
%% Adaptive trimming based on centerline length
n_pts = size(interp_pts, 1);
if total_length >= min_length_for_trimming
 % Long centerline: apply trimming to remove potentially noisy ends
 start_idx = floor(n_pts * trim_percentage);
 end_idx = ceil(n_pts * (1 - trim_percentage));
 
 fprintf('📏 Long centerline (%.1f mm): Trimming %.1f%% from each end\n', ...
 total_length, trim_percentage * 100);
 fprintf(' Using slices %d to %d (out of %d total)\n', start_idx, end_idx, n_pts);
else
 % Short centerline: use full length to preserve all available data
 start_idx = 1;
 end_idx = n_pts;
 
 fprintf('📏 Short centerline (%.1f mm): Using full length (no trimming)\n', total_length);
 fprintf(' Using all %d slices\n', n_pts);
end
% Apply the trimming
interp_pts = interp_pts(start_idx:end_idx, :);
%% Compute tangent vectors between each pair of points
norm_vec = diff(interp_pts);
CSA_slices = zeros(size(norm_vec,1),1);
for itr_slice = 1:size(norm_vec,1)
 temp = null(norm_vec(itr_slice,:));
 slicing_plane = [interp_pts(itr_slice,:); temp(:,1)'; temp(:,2)'];
 xsec_pts = XsecByPlane(vertices, faces, slicing_plane);
 
 if isempty(xsec_pts) || size(xsec_pts,1) < 3
 CSA_slices(itr_slice) = NaN;
 continue;
 end
 
 % Sort points in sequence
 seq_pts = zeros(size(xsec_pts));
 seq_pts(1,:) = xsec_pts(1,:);
 xsec_pts(1,:) = [];
 
 for k = 2:size(seq_pts,1)
 idx = knnsearch(xsec_pts, seq_pts(k-1,:));
 seq_pts(k,:) = xsec_pts(idx,:);
 xsec_pts(idx,:) = [];
 end
 
 % Rotate to XY plane and compute CSA
 rot_pts = rotate_pointcloud(seq_pts, norm_vec(itr_slice,:), [0 0 1], interp_pts(itr_slice,:));
 CSA_slices(itr_slice) = polyarea(rot_pts(:,1), rot_pts(:,2));
end
%% Output statistics
[max_val, idx_max] = max(CSA_slices, [], 'omitnan');
CSA_stats.max = max_val;
CSA_stats.mean = mean(CSA_slices, 'omitnan');
CSA_stats.median = median(CSA_slices, 'omitnan');
CSA_stats.max_index = idx_max;
% ✅ Add full slicing info so it can be visualized
CSA_stats.slice_points = interp_pts; % Each center point of a slice
CSA_stats.slice_vectors = norm_vec; % Normal direction for each slice
CSA_stats.CSA_slices = CSA_slices; % All CSA values
% ✅ Add trimming info for debugging
CSA_stats.total_length = total_length;
CSA_stats.trimmed = total_length >= min_length_for_trimming;
CSA_stats.extended = total_length < min_length_for_trimming;
CSA_stats.trim_info = struct('start_idx', start_idx, 'end_idx', end_idx, ...
 'total_slices', n_pts, 'used_slices', length(CSA_slices));
fprintf('📊 CSA Analysis: %d slices, Max: %.2f mm², Mean: %.2f mm²\n', ...
 length(CSA_slices), CSA_stats.max, CSA_stats.mean);
end
